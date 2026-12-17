// Simulation-only approval state machine. Abstract tokens, not insulin settings.
// No Loop/pump/CGM APIs, no dose calculations, and no scheduled tasks.
// Run locally: node --test SaturdayApprovalSimulator.test.cjs
const {test} = require('node:test');
const assert = require('node:assert/strict');
const KEYS = ['basal', 'sensitivity', 'carbRatio'];
const START = Date.parse('2026-12-19T00:00:00Z'); // fixed mock review window, not local scheduling
const END = START + 24 * 60 * 60 * 1000;
const CURRENT = {basal:'mock-basal-A', sensitivity:'mock-sensitivity-A', carbRatio:'mock-carb-A'};
const PROPOSED = {basal:'mock-basal-B', sensitivity:'mock-sensitivity-B', carbRatio:'mock-carb-B'};

class MockReview {
  #current = {...CURRENT};
  #revision = 1;
  #review;
  snapshot() { return {profile:{...this.#current}, revision:this.#revision}; }
  stage(id, now) {
    if (now < START || now >= END || this.#review) return false;
    this.#review = {id, baseRevision:this.#revision, state:'pending', proposed:{...PROPOSED}};
    return true;
  }
  status() { return this.#review?.state ?? 'none'; }
  expire(now) {
    if (now >= END && this.status() === 'pending') this.#review.state = 'expired';
  }
  decide(id, action, selected, now, simulateFailure = false) {
    this.expire(now);
    const r = this.#review;
    if (!r || r.id !== id || r.state !== 'pending' || now < START || now >= END) return false;
    if (action === 'decline') { r.state = 'declined'; return true; }
    if (action !== 'approve' || !Array.isArray(selected) || selected.length === 0 ||
        new Set(selected).size !== selected.length || selected.some(k => !KEYS.includes(k))) return false;
    if (r.baseRevision !== this.#revision) { r.state = 'stale'; return false; }
    const candidate = {...this.#current};
    for (const key of selected) candidate[key] = r.proposed[key];
    if (simulateFailure) { r.state = 'failed'; return false; }
    this.#current = candidate; // mock store only; all-or-nothing
    this.#revision += 1;
    r.state = 'applied-in-simulator';
    return true;
  }
  simulateExternalEdit() { this.#current = {...this.#current, basal:'mock-basal-C'}; this.#revision += 1; }
}

test('staging a review does not change anything', () => {
  const m = new MockReview(); assert.equal(m.stage('week1', START), true); assert.deepEqual(m.snapshot().profile, CURRENT);
});
test('approval changes only the selected mock token', () => {
  const m = new MockReview(); m.stage('week1', START);
  assert.equal(m.decide('week1', 'approve', ['sensitivity'], START + 1), true);
  assert.deepEqual(m.snapshot(), {profile:{...CURRENT, sensitivity:PROPOSED.sensitivity}, revision:2});
});
test('decline leaves the previous mock profile intact', () => {
  const m = new MockReview(); m.stage('week1', START);
  assert.equal(m.decide('week1', 'decline', [], START + 1), true);
  assert.deepEqual(m.snapshot().profile, CURRENT);
  assert.equal(m.decide('week1', 'approve', KEYS, START + 2), false);
});
test('missed or expired review never changes mock settings', () => {
  const m = new MockReview(); m.stage('week1', START); m.expire(END);
  assert.equal(m.status(), 'expired');
  assert.equal(m.decide('week1', 'approve', KEYS, END), false);
  assert.deepEqual(m.snapshot().profile, CURRENT);
});
test('duplicate approval cannot apply the proposal twice', () => {
  const m = new MockReview(); m.stage('week1', START);
  assert.equal(m.decide('week1', 'approve', KEYS, START + 1), true);
  assert.equal(m.decide('week1', 'approve', KEYS, START + 2), false);
  assert.equal(m.snapshot().revision, 2);
});
test('wrong review id, invalid selections, and outside-window staging are rejected', () => {
  const m = new MockReview();
  assert.equal(m.stage('week1', START - 1), false);
  assert.equal(m.stage('week1', START), true);
  assert.equal(m.decide('wrong', 'approve', KEYS, START + 1), false);
  assert.equal(m.decide('week1', 'approve', [], START + 1), false);
  assert.equal(m.decide('week1', 'approve', ['basal','basal'], START + 1), false);
  assert.equal(m.decide('week1', 'approve', ['unknown'], START + 1), false);
  assert.deepEqual(m.snapshot().profile, CURRENT);
});
test('a stale review cannot overwrite a newer mock profile', () => {
  const m = new MockReview(); m.stage('week1', START); m.simulateExternalEdit();
  const before = m.snapshot();
  assert.equal(m.decide('week1', 'approve', KEYS, START + 1), false);
  assert.equal(m.status(), 'stale'); assert.deepEqual(m.snapshot(), before);
});
test('simulated application failure leaves every mock field unchanged', () => {
  const m = new MockReview(); m.stage('week1', START);
  assert.equal(m.decide('week1', 'approve', KEYS, START + 1, true), false);
  assert.equal(m.status(), 'failed'); assert.deepEqual(m.snapshot().profile, CURRENT);
});
