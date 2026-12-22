#!/usr/bin/env node
// Classifies a pull request as low / medium / high risk from its changed files.
// Input: JSON array of { filename, additions, deletions } (the shape returned by
// `gh api repos/:owner/:repo/pulls/:n/files`).
// Output: JSON { risk, size, totalLines, reasons[] }.
//
// Rules live in RULES below so they are easy to read (and tweak) live in a demo.

const fs = require('node:fs');

const RULES = {
  // Touching any of these always means a human must look.
  sensitive: [
    /^src\/auth\//,
    /^src\/payments\//,
    /^\.github\//,
    /^scripts\//, // the automation's own policy
    /^\.coderabbit\.ya?ml$/,
    /^infra\//,
    /^migrations\//,
    /(^|\/)package(-lock)?\.json$/,
    /(^|\/)\.env/,
    /(^|\/)Dockerfile$/,
  ],
  // Changes that cannot affect runtime behaviour.
  safe: [/^docs\//, /\.md$/, /^test\//, /\.test\.js$/, /^LICENSE$/],
  highLines: 300,
  mediumLines: 50,
};

const SIZE_BUCKETS = [
  [10, 'XS'],
  [50, 'S'],
  [250, 'M'],
  [500, 'L'],
  [Infinity, 'XL'],
];

function sizeLabel(total) {
  return SIZE_BUCKETS.find(([max]) => total <= max)[1];
}

function classify(files) {
  const reasons = [];
  const totalLines = files.reduce((n, f) => n + (f.additions || 0) + (f.deletions || 0), 0);
  const size = sizeLabel(totalLines);

  if (files.length === 0) {
    return { risk: 'low', size, totalLines, reasons: ['No file changes'] };
  }

  const sensitive = files.filter((f) => RULES.sensitive.some((re) => re.test(f.filename)));
  if (sensitive.length) {
    reasons.push(`Touches sensitive paths: ${sensitive.map((f) => f.filename).join(', ')}`);
    return { risk: 'high', size, totalLines, reasons };
  }
  if (totalLines > RULES.highLines) {
    reasons.push(`Large change: ${totalLines} lines (> ${RULES.highLines})`);
    return { risk: 'high', size, totalLines, reasons };
  }

  const unsafe = files.filter((f) => !RULES.safe.some((re) => re.test(f.filename)));
  if (unsafe.length === 0) {
    reasons.push('Only docs and/or tests changed');
    return { risk: 'low', size, totalLines, reasons };
  }

  reasons.push(`Runtime code changed: ${unsafe.map((f) => f.filename).join(', ')}`);
  if (totalLines > RULES.mediumLines) reasons.push(`${totalLines} lines changed`);
  return { risk: 'medium', size, totalLines, reasons };
}

module.exports = { classify, sizeLabel, RULES };

if (require.main === module) {
  const input = process.argv[2] ? fs.readFileSync(process.argv[2], 'utf8') : fs.readFileSync(0, 'utf8');
  process.stdout.write(JSON.stringify(classify(JSON.parse(input)), null, 2) + '\n');
}
