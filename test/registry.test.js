const test = require('node:test');
const assert = require('node:assert/strict');
const { getTool, tools } = require('../tool-registry');

test('registry only resolves approved tools', () => {
  assert.equal(Object.keys(tools).length, 15);
  assert.equal(getTool('pocketbase').slug, 'pocketbase');
  assert.equal(getTool('spiderfoot').slug, 'spiderfoot');
  assert.equal(getTool('not-a-tool'), null);
});

test('repository destinations stay inside the toolbox registry', () => {
  for (const tool of Object.values(tools)) {
    assert.equal(tool.type, 'local_service');
    assert.match(tool.directory, /^[a-z0-9-]+$/);
  }
});
