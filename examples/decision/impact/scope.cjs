// The reviewer chooses the clients, the official's information and the
// questions. Never take a file name, command or menu from a saved answer.
const base = 'examples/decision/';
const book = id => base + id + '.parts';
const inventory = id => base + 'impact/' + id + '.json';
const exclusive = base + 'exclusive.contract';
const vote = 'vote.passed', notice = 'notice.passed', entry = 'disposition';
const council = ['council', 'council-half'];
const trusts = [
  {id: 'pair',       menu: entry,      report: vote},
  {id: 'pair-half',  menu: entry,      report: vote},
  {id: 'no-split',   menu: entry,      report: vote},
  {id: 'notice',     menu: entry,      report: notice},
  {id: 'referral',   menu: 'response', report: notice},
];
const versions = [...council, ...trusts.map(t => t.id)];
const comparisons = [
  ['review', 'council', 'council-half', vote],
  ['review', 'pair', 'pair-half', vote],
  ['review', 'pair', 'pair-half', entry],
  ['review', 'pair-half', 'no-split', entry],
  ['domains', 'pair-half', 'no-split', entry],
  ['review', 'pair', 'notice', entry],
  ['review', 'notice', 'referral', entry],
];
const files = [
  ...versions.map(book), exclusive,
  ...['council', 'trust', 'notice', 'exclusive'].map(inventory),
  ...['council.law', 'entitled.law', 'ballots.law', 'council.terms', 'electorate.terms',
      'trustees.law', 'pair.law', 'signatures.law', 'register.law', 'no-split.law',
      'referral.law', 'trustees.terms', 'register.terms', 'referral.terms'].map(p => base + p),
  ...['majority.lib', 'majority.law', 'majority.contract', 'majority.terms',
      'half.lib', 'half.law', 'half.contract'].map(p => 'library/decision/' + p),
];

const plans = ['East', 'West'], entries = ['fileEast', 'fileWest', 'close'];
const rosters = {[vote]: plans, [notice]: plans, [entry]: entries, response: [...entries, 'refer']};
function questions({menu, report}) {
  return [...new Set([vote, entry, menu, report])].flatMap(name =>
    rosters[name].map(arg => name + '(' + arg + ')'));
}
function verify(id, extra = false) {
  const client = trusts.find(t => t.id === id);
  const list = !client ? 'council' : client.report === vote ? 'trust' : 'notice';
  return ['verify', book(id), ...(extra ? [exclusive] : []), '--expect',
    inventory(extra ? 'exclusive' : list), '--json'];
}
function compare([op, a, b, relation]) {
  return ['snapshot', op, book(a), book(b), relation];
}
const requests = [
  ...comparisons.map(compare),
  ...versions.map(id => verify(id)),
  ...trusts.flatMap(t => {
    const {id, menu, report} = t;
    return [
      verify(id, true), ['explore', book(id)],
      ...questions(t).map(target => ['snapshot', 'ask', book(id), target]),
      ['plan', book(id), menu, report],
      ['inquire', book(id), menu, report, '--json'],
      ['preserve', book(id), menu, '--from', report],
    ];
  }),
];

module.exports = {book, exclusive, vote, entry, trusts, versions, comparisons, files,
  rosters, questions, verify, compare, requests};
