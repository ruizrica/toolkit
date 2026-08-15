const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const scriptPath = path.resolve(__dirname, '../sync-toolkit.sh');

function run(args, env = {}) {
  const merged = { ...process.env, ...env };
  for (const [key, value] of Object.entries(env)) {
    if (value === undefined || value === null) delete merged[key];
  }
  return spawnSync('bash', [scriptPath, ...args], {
    encoding: 'utf8',
    env: merged,
  });
}

test('maps anthropic Claude models onto github-copilot ids', () => {
  const result = run([
    '--provider', 'github-copilot',
    '--map-model', 'anthropic/claude-sonnet-4-6',
  ]);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim(), 'github-copilot/claude-sonnet-4.6');
});

test('accepts copilot alias and strips dated anthropic ids', () => {
  const result = run([
    '--provider', 'copilot',
    '--map-model', 'anthropic/claude-haiku-4-5-20251001',
  ]);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim(), 'github-copilot/claude-haiku-4.5');
});

test('maps github-copilot models back to anthropic', () => {
  const result = run([
    '--provider', 'claude',
    '--map-model', 'github-copilot/claude-sonnet-4.6',
  ]);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim(), 'anthropic/claude-sonnet-4-6');
});

test('leaves openrouter models unchanged for anthropic provider', () => {
  const result = run([
    '--provider', 'anthropic',
    '--map-model', 'openrouter/google/gemini-2.5-flash',
  ]);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim(), 'openrouter/google/gemini-2.5-flash');
});

test('detects github-copilot from models.json', () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'toolkit-provider-'));
  const modelsJson = path.join(tmp, 'models.json');
  fs.writeFileSync(modelsJson, JSON.stringify({
    default: { provider: 'github-copilot', model: 'claude-sonnet-4.6' },
  }));
  const env = { TOOLKIT_MODELS_JSON: modelsJson, TOOLKIT_PROVIDER: null };
  const result = run(['--detect-provider'], env);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim(), 'github-copilot');
});

test('defaults to anthropic when no provider is configured', () => {
  const env = {
    TOOLKIT_PROVIDER: '',
    TOOLKIT_MODELS_JSON: path.join(os.tmpdir(), 'missing-toolkit-models.json'),
  };
  const result = run(['--detect-provider'], env);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim(), 'anthropic');
});

test('rewrites synced agent frontmatter for github-copilot', () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'toolkit-sync-'));
  const piHome = path.join(tmp, 'pi-agent');
  const result = run([
    '--provider', 'github-copilot',
  ], {
    PI_AGENT_DIR: piHome,
    TOOLKIT_DIR: path.join(tmp, 'unused-toolkit'),
  });
  assert.equal(result.status, 0, result.stderr);

  const cursor = fs.readFileSync(path.join(piHome, '.pi/agents/toolkit/cursor-agent.md'), 'utf8');
  assert.match(cursor, /^model: github-copilot\/claude-sonnet-4\.6$/m);

  const gemini = fs.readFileSync(path.join(piHome, '.pi/agents/toolkit/gemini-agent.md'), 'utf8');
  assert.match(gemini, /^model: openrouter\/google\/gemini-2\.5-flash$/m);

  assert.equal(
    fs.readFileSync(path.join(piHome, 'scripts/sync-toolkit.sh'), 'utf8'),
    fs.readFileSync(scriptPath, 'utf8'),
  );
});

test('keeps anthropic frontmatter when Claude is the selected provider', () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'toolkit-sync-claude-'));
  const result = run([
    '--provider', 'anthropic',
  ], {
    PI_AGENT_DIR: path.join(tmp, 'pi-agent'),
    TOOLKIT_DIR: path.join(tmp, 'unused-toolkit'),
  });
  assert.equal(result.status, 0, result.stderr);
  const cursor = fs.readFileSync(path.join(tmp, 'pi-agent/.pi/agents/toolkit/cursor-agent.md'), 'utf8');
  assert.match(cursor, /^model: anthropic\/claude-sonnet-4-6$/m);
});
