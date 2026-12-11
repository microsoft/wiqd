import { joinSession } from '@github/copilot-sdk/extension';
import { fork } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { isDeepStrictEqual } from 'node:util';
import { realpath, readFile, stat } from 'node:fs/promises';
import path from 'node:path';

// Only use a trusted installation selected before Copilot started. Never load JS from tool arguments, the validation report, NODE_PATH or cwd.
async function installation() {
  const configured = process.env.WIQD_REPAIR_CLI_ROOT;
  if (!configured || !path.isAbsolute(configured))
    throw Error(
      'Set WIQD_REPAIR_CLI_ROOT to the trusted WIQD host package directory before starting Copilot.',
    );
  const host = await realpath(configured);
  if (
    JSON.parse(await readFile(path.join(host, 'package.json'), 'utf8')).name !== '@microsoft/wiqd'
  )
    throw Error('Invalid WIQD host package.');
  const packages = [
    path.join(host, 'extensions', 'wiqd-ext-validate'),
    path.join(path.dirname(host), 'wiqd-ext-validate'),
  ];
  for (const pkg of packages) {
    const file = path.join(pkg, 'desktop', 'worker.mjs');
    if (
      await stat(file).then(
        (s) => s.isFile(),
        () => false,
      )
    ) {
      const node = await realpath(
        process.env.WIQD_NODE ?? path.join(process.env.ProgramFiles, 'nodejs', 'node.exe'),
      );
      if (path.basename(node).toLowerCase() !== 'node.exe')
        throw Error('Expected the trusted Node executable.');
      return { node, worker: await realpath(file) };
    }
  }
  throw Error('Matching WIQD validation worker not installed.');
}
const text = { type: 'string', minLength: 1, maxLength: 4096 };
const schema = (properties, required) => ({
  type: 'object',
  additionalProperties: false,
  properties,
  required,
});
// Only the live built-in ask_user human event can answer a challenge. Its ordinary tool
// result, generic SDK elicitation, conversation history and model arguments are not grants.
async function askHuman(session, message, properties, signal) {
  signal.throwIfAborted();
  const toolCallId = randomUUID();
  // ask_user records its displayed schema without a root required list. Check the actual
  // selected decision and every requested text value explicitly before accepting.
  const requestedSchema = { type: 'object', properties };
  let settle;
  const evidence = new Promise((resolve) => {
    settle = resolve;
  });
  const off = session.on('human_response.recorded', ({ data, agentId, checkpoint, occurredAt }) => {
    if (agentId || checkpoint || occurredAt || data.toolCallId !== toolCallId) return;
    const r = data.response;
    settle(
      data.actor === 'human_response' &&
        data.requestId &&
        r?.responseKind === 'ask_user' &&
        !r.action &&
        r.message === message &&
        isDeepStrictEqual(r.requestedSchema, requestedSchema)
        ? r.content
        : null,
    );
  });
  const cancel = () => settle(null);
  signal.addEventListener('abort', cancel, { once: true });
  try {
    const execution = session.rpc.tools.execute({
      name: 'ask_user',
      toolCallId,
      arguments: { message, requestedSchema },
    });
    // Some hosts can return a string without supplying attributable evidence. Never parse that string for approval.
    let grace,
      finished = false;
    try {
      void execution.then(() => {
        if (!finished) grace = setTimeout(cancel, 1500);
      }, cancel);
      return await evidence;
    } finally {
      finished = true;
      clearTimeout(grace);
    }
  } finally {
    off();
    signal.removeEventListener('abort', cancel);
  }
}

function displayText(value) {
  return String(value).replace(
    /[\p{Cc}\p{Cf}\u2028\u2029]/gu,
    (c) => String.fromCharCode(92) + 'u' + c.codePointAt(0).toString(16).padStart(4, '0'),
  );
}
export async function terminalChoice(session, { description: d, fields }, signal, isCurrent) {
  const listing = d.operation === 'confirm final listing';
  const accept = listing ? 'Confirm listing' : 'Fix and revalidate';
  const operations = {
    source: 'Edit the validated source file',
    replace: 'Replace the working ZIP',
    export: 'Export a new ZIP',
    listing: 'Create a repaired listing',
  };
  const lines = listing
    ? [
        'Confirm the listing for these exact package bytes.',
        `ZIP: ${displayText(d.packagePath)}`,
        `Listing: ${displayText(d.listingPath)}`,
      ]
    : [
        `WIQD · ${displayText(d.mode)} validation`,
        ...d.findings.map((f) => `• ${displayText(f.finding)} (${displayText(f.target)})`),
        `${operations[d.operation]}: ${displayText(d.destination)}`,
        ...(d.original !== d.destination ? [`Original: ${displayText(d.original)}`] : []),
        ...(d.env ? [`Environment: ${displayText(d.env)}`] : []),
        ...(d.listing ? [`Working listing: ${displayText(d.listing)}`] : []),
        ...(d.listingOutput ? [`Listing output: ${displayText(d.listingOutput)}`] : []),
        ...fields
          .filter((f) => f.value)
          .map((f) => `${displayText(f.target)}: ${displayText(f.value)}`),
        ...(fields.some((f) => !f.value)
          ? ['Missing values will be requested in this terminal before writing.']
          : []),
      ];
  if (listing) {
    // Include the complete final listing and relative asset identities as labeled values, not a JSON dump.
    const append = (key, v) => {
      if (v !== null && typeof v === 'object') {
        for (const [k, item] of Object.entries(v)) append(`${key}.${displayText(k)}`, item);
      } else lines.push(`${key}: ${displayText(v)}`);
    };
    append('Listing', d.document);
    append('Assets', d.assets);
  }
  const message = lines.join('\n');
  if (Buffer.byteLength(message) > 256 * 1024 || !(await isCurrent()))
    throw Error('Cannot display this repair in the current terminal.');
  const decision = await askHuman(
    session,
    message,
    {
      decision: {
        type: 'string',
        title: listing ? 'Listing confirmation' : 'Repair this finding?',
        oneOf: [
          { const: 'decline', title: 'Not now' },
          { const: 'accept', title: accept },
        ],
        default: 'decline',
      },
    },
    signal,
  );
  if (decision?.decision !== 'accept' || !(await isCurrent())) return { action: 'decline' };
  const missing = fields.map((f, i) => [f, i]).filter(([f]) => !f.value.trim());
  const answers = missing.length
    ? await askHuman(
        session,
        'Supply the missing repair values. Esc cancels without writing.',
        Object.fromEntries(
          missing.map(([f, i]) => [`field${i}`, { type: 'string', title: displayText(f.target) }]),
        ),
        signal,
      )
    : {};
  if (!answers || !(await isCurrent())) return { action: 'decline' };
  const values = fields.map((f, i) => (f.value.trim() ? f.value : answers[`field${i}`]));
  return values.every((v) => typeof v === 'string' && v.trim() && v.length <= 8000)
    ? { action: 'accept', values }
    : { action: 'decline' };
}
const operations = ['validate', 'offer', 'apply', 'verify'];
const definitions = [
  {
    name: 'wiqd_validate_for_repair',
    description:
      'Validate once and retain the baseline for repair. For the current Source project send only {"mode":"source"}; omit path and ai-mode. For another Source path or environment, add only path or env. Package/Marketplace upload the ZIP: use only for requested checks. On invalid_validation_input correct the arguments to this tool, never switch to shell validation.',
    parameters: schema(
      {
        mode: { enum: ['source', 'package', 'marketplace'], type: 'string' },
        path: text,
        env: text,
        'package-file': text,
        'listing-file': text,
        'ai-mode': {
          type: 'string',
          enum: ['off', 'auto', 'copilot'],
          description: 'Marketplace only. Omit for Source and Package.',
        },
        'ai-evidence-file': text,
        'functional-evidence-file': text,
      },
      ['mode'],
    ),
  },
  {
    name: 'wiqd_offer_plugin_repair',
    description:
      'Offer the displayed findings in the current Copilot terminal (arrows / Enter, Esc cancels); only a human selection of Fix and revalidate invokes wiqd plugin repair. Propose text or leave the value empty for the user to fill. No direct writes. After an applied edit the caller checks the returned outputs.',
    parameters: schema(
      {
        baseline: text,
        edits: {
          description:
            'Use only the numbered findings returned alongside this baseline, not the failed policy preview. Pick ONE allowed target per distinct finding. Different findings may share a target with the same value. On invalid_offer_input correct the proposal on this baseline; never revalidate to retry.',
          type: 'array',
          minItems: 1,
          maxItems: 32,
          items: schema(
            {
              finding: { type: 'integer', minimum: 0 },
              target: text,
              value: { type: 'string', maxLength: 8000 },
            },
            ['finding', 'target', 'value'],
          ),
        },
        output: {
          ...text,
          description:
            'Optional destination for a new ZIP export only. Omit for Source and listing-only repair. Never pass the baseline directory.',
        },
      },
      ['baseline', 'edits'],
    ),
  },
  {
    name: 'wiqd_apply_repair_fields',
    description:
      'The scoped edit tool for the running public repair command. Only when state is awaiting_scoped_edits, apply all returned targets to the same baseline. The human-reviewed values are already held privately. Cannot start repair or supply new fields or values.',
    parameters: schema(
      { baseline: text, targets: { type: 'array', minItems: 1, maxItems: 32, items: text } },
      ['baseline', 'targets'],
    ),
  },
  {
    name: 'wiqd_verify_plugin_repair',
    description:
      'Resume the pending independent Marketplace validation only after fresh evidence for the repaired outputs has been prepared. Never starts another repair.',
    parameters: schema(
      { baseline: text, 'ai-evidence-file': text, 'functional-evidence-file': text },
      ['baseline'],
    ),
  },
];
// Current Copilot starts the SDK bootstrap over stdio; older hosts used fork IPC.
// This only selects the transport. A tool call still needs foreground metadata,
// and a write still needs the signed host ancestry and an attributable terminal decision.
// The Windows single-executable launcher repeats its executable at argv[1].
const entry = process.argv[1] === process.execPath ? process.argv[2] : process.argv[1];
const directHost =
  process.ppid > 0 &&
  process.env.COPILOT_EXTENSION_PARENT_PID === String(process.ppid) &&
  path.basename(entry ?? '') === 'extension_bootstrap.mjs';
if (
  process.platform === 'win32' &&
  process.env.SESSION_ID &&
  process.env.COPILOT_EXTENSION_SANDBOXED !== '1' &&
  (directHost || (process.env.COPILOT_EXTENSION_PARENT_PID === undefined && process.connected)) &&
  process.env.WIQD_REPAIR_CLI_ROOT
) {
  const { node, worker } = await installation();
  let child,
    workspace,
    request,
    session,
    busy = false,
    phase = 'idle',
    promptTurn = 0,
    roundTurn = 0,
    retainedBaseline,
    replacementController,
    choicePending = false,
    choiceController;
  function reset() {
    choiceController?.abort();
    replacementController?.abort();
    retainedBaseline = undefined;
    choicePending = false;
    const c = child;
    child = undefined;
    phase = 'idle';
    request?.reject(Error('Copilot repair session ended.'));
    request = undefined;
    if (c?.connected) c.send({ op: 'close' }, () => {});
  }
  async function confirmReplacement(args, turn) {
    const controller = new AbortController();
    replacementController = controller;
    const timeout = setTimeout(() => controller.abort(), 300000);
    try {
      const target = args.mode === 'source' ? (args.path ?? workspace) : args['package-file'];
      const details = [target, args.env, args['listing-file']]
        .filter(Boolean)
        .map(displayText)
        .join(' · ');
      const answer = await askHuman(
        session,
        `End the pending repair round and start a new ${displayText(args.mode)} validation?\n${details}\n${args.mode === 'source' ? '' : 'This check uploads the selected ZIP. '}This does not approve any edits.`,
        {
          decision: {
            type: 'string',
            title: 'Pending repair round',
            oneOf: [
              { const: 'keep', title: 'Keep current round' },
              { const: 'replace', title: 'Start new validation' },
            ],
            default: 'keep',
          },
        },
        controller.signal,
      );
      const meta = await session.rpc.metadata.snapshot();
      if (
        answer?.decision !== 'replace' ||
        controller.signal.aborted ||
        promptTurn !== turn ||
        meta.sessionId !== session.sessionId ||
        meta.isRemote ||
        meta.currentMode !== 'interactive' ||
        meta.workingDirectory !== workspace
      )
        throw Error('Pending repair round was not replaced.');
    } finally {
      clearTimeout(timeout);
      replacementController = undefined;
    }
  }
  async function call(op, args, inv) {
    if (!session || inv.sessionId !== session.sessionId || busy)
      throw Error('No available foreground WIQD repair session.');
    busy = true;
    const turn = promptTurn;
    try {
      const metadata = await session.rpc.metadata.snapshot();
      if (turn !== promptTurn) throw Error('A newer user message arrived before this action.');
      if (
        metadata.isRemote ||
        metadata.currentMode !== 'interactive' ||
        metadata.sessionId !== inv.sessionId ||
        !path.isAbsolute(metadata.workingDirectory)
      )
        throw Error('A local interactive Copilot session is required.');
      if (workspace && metadata.workingDirectory !== workspace) reset();
      workspace = metadata.workingDirectory;
      if (op === 'validate') {
        if (child) {
          if (phase !== 'offer' || turn === roundTurn)
            throw Error('A validation round was already started for this request.');
          // A new message might only clarify the old repair. The model's tool selection cannot discard it.
          roundTurn = turn;
          await confirmReplacement(args, turn);
          reset();
        }
        roundTurn = turn;
        const env = { ...process.env };
        delete env.NODE_OPTIONS;
        delete env.NODE_PATH;
        child = fork(worker, [], {
          execPath: node,
          cwd: workspace,
          execArgv: [],
          env,
          stdio: ['ignore', 'ignore', 'pipe', 'ipc'],
          windowsHide: true,
        });
        child.stderr.resume();
        const c = child;
        c.on('message', async (m) => {
          if (c !== child || !request) return;
          if (m.op === 'terminalChoice') {
            if (choiceController) return;
            const controller = new AbortController();
            choiceController = controller;
            const activeRequest = request;
            const current = async () => {
              const meta = await session.rpc.metadata.snapshot();
              return (
                !controller.signal.aborted &&
                child === c &&
                request === activeRequest &&
                !meta.isRemote &&
                meta.currentMode === 'interactive' &&
                meta.sessionId === session.sessionId &&
                meta.workingDirectory === workspace
              );
            };
            const timeout = setTimeout(() => controller.abort(), 300000);
            let answer = { action: 'decline' };
            try {
              answer = await terminalChoice(session, m, controller.signal, current);
            } catch {
              /* Missing human evidence or an unsupported host never grants repair. */
            } finally {
              clearTimeout(timeout);
              if (choiceController === controller) choiceController = undefined;
            }
            if (child === c && c.connected && request === activeRequest)
              c.send({ op: 'terminalAnswer', id: m.id, answer }, () => {});
            return;
          }
          const r = request;
          request = undefined;
          m.ok ? r.resolve(m.result) : r.reject(Error(m.error ?? 'Repair failed.'));
        });
        c.on('error', () => {
          if (child === c) reset();
        });
        c.on('exit', () => {
          if (child === c) reset();
        });
      }
      if (!child?.connected) throw Error('No retained validation run.');
      const expected = { validate: 'idle', offer: 'offer', apply: 'edit', verify: 'evidence' };
      if (phase !== expected[op]) throw Error('Action is not valid for this WIQD round.');
      if (op !== 'validate') {
        // Reject stale continuations before they reach the new worker and consume its baseline.
        if (!retainedBaseline || args.baseline !== retainedBaseline)
          throw Error('No matching repairable baseline.');
        roundTurn = turn;
      }
      const pendingBeforeOffer = choicePending;
      if (op === 'offer') choicePending = false;
      // Older tool definitions exposed a reportOnly flag. Never forward it to the CLI or let
      // a stale model-generated flag suppress the user's choice on this interactive route.
      const validationArgs = { ...args };
      delete validationArgs.reportOnly;
      const result = await new Promise((resolve, reject) => {
        request = { resolve, reject };
        child.send(op === 'validate' ? { op, args: validationArgs } : { ...args, op }, (err) => {
          if (err) reset();
        });
      });
      if (op === 'offer' && result.state === 'invalid_offer_input') {
        choicePending = pendingBeforeOffer;
        return result; // No choice was presented; keep the same round in its offer phase.
      }
      if (op === 'validate' && result.state === 'invalid_validation_input') {
        reset(); // Only preflight rejection proves no validator or upload was started.
        return result;
      }
      if (op === 'validate') retainedBaseline = result.baseline;
      else if (result.next?.baseline) retainedBaseline = result.next.baseline;
      phase =
        result.state === 'awaiting_scoped_edits'
          ? 'edit'
          : result.requiresFreshEvidence
            ? 'evidence'
            : result.findings?.length || result.next?.findings?.length
              ? 'offer'
              : 'done';
      if (
        op === 'validate' &&
        phase === 'offer' &&
        result.findings.some((f) => f.targets.some((t) => t !== 'functional-evidence.json'))
      ) {
        choicePending = true;
        return {
          ...result,
          state: 'awaiting_repair_choice',
          next: 'Show the findings, then call wiqd_offer_plugin_repair with this baseline now. Only the user can choose Fix and revalidate or Not now.',
        };
      }
      return result;
    } finally {
      busy = false;
    }
  }
  session = await joinSession({
    tools: definitions.map((def, i) => ({
      ...def,
      // A shell check cannot be adopted later as the baseline of a desktop repair round.
      defer: 'never',
      handler: async (args, inv) => JSON.stringify(await call(operations[i], args, inv)),
    })),
    hooks: {
      onSessionStart: async (input) => {
        workspace = input.workingDirectory;
      },
      onUserPromptSubmitted: async (input) => {
        if (session && input.sessionId === session.sessionId) {
          promptTurn++;
          replacementController?.abort();
          choicePending = false;
          if (phase === 'done' || input.workingDirectory !== workspace) reset();
          workspace = input.workingDirectory;
        }
      },
      onAgentStop: async (input) => {
        if (
          !choicePending ||
          phase !== 'offer' ||
          busy ||
          input.stopHookActive ||
          input.stopReason !== 'end_turn' ||
          input.sessionId !== session?.sessionId ||
          input.workingDirectory !== workspace
        )
          return;
        choicePending = false;
        return {
          decision: 'block',
          reason:
            'WIQD validation returned awaiting_repair_choice. Show its findings and call wiqd_offer_plugin_repair to present Fix and revalidate / Not now. This reminder is not permission to repair.',
        };
      },
      onSessionEnd: async () => reset(),
    },
  });
  session.on('abort', reset);
  session.on('session.shutdown', reset);
  process.once('disconnect', reset);
  process.once('SIGTERM', () => {
    reset();
    process.exit(0);
  });
}
