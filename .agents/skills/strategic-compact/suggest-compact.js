'use strict';

const fs = require('fs');
const path = require('path');
const os = require('os');
const { log } = require('../../scripts/lib/utils');

const COUNTER_FILE = path.join(os.tmpdir(), 'ecc-ios-edit-counter.json');
const SUGGEST_INTERVAL = 15;

function run(rawInput) {
  let counter = { count: 0, lastSuggested: 0 };

  try {
    counter = JSON.parse(fs.readFileSync(COUNTER_FILE, 'utf8'));
  } catch {
    // Missing or corrupt file — use defaults
  }

  counter.count++;

  if (counter.count - counter.lastSuggested >= SUGGEST_INTERVAL) {
    log('Compact', `${counter.count} edits this session. Consider compacting to preserve context.`);
    counter.lastSuggested = counter.count;
  }

  try {
    fs.writeFileSync(COUNTER_FILE, JSON.stringify(counter));
  } catch {
    // Non-critical, ignore
  }

  return rawInput;
}

module.exports = { run };
