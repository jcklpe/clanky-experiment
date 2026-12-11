"""Independent standard-library checks of passage means and rank correlations from raw ratings."""
import csv, math, statistics
from collections import defaultdict

def read(path):
    with open(path) as stream:
        return list(csv.DictReader(stream))

def near(a,b):
    assert math.isclose(float(a),float(b),rel_tol=1e-10,abs_tol=1e-10),(a,b)

def ranks(values):
    values=[round(v,12) for v in values]
    positions=defaultdict(list)
    for i,(_,j) in enumerate(sorted((v,j) for j,v in enumerate(values)),1):
        positions[values[j]].append(i)
    return [statistics.mean(positions[v]) for v in values]

def rho(x,y):
    x=ranks(x); y=ranks(y)
    mx=statistics.mean(x); my=statistics.mean(y)
    return sum((a-mx)*(b-my) for a,b in zip(x,y))/math.sqrt(sum((a-mx)**2 for a in x)*sum((b-my)**2 for b in y))

items=['llm_style','generality','template_like','vividness','personal_experience']
ratings=read('data/raw/Group6_P4_synthetic_ratings.csv')
by_passage=defaultdict(lambda:defaultdict(list))
for r in ratings:
    if r['assigned_label']=='no_label':
        for item in items:
            if r[item]: by_passage[r['passage_id']][item].append(float(r[item]))
passages=read('data/derived/no_label_passage_summary.csv')
for p in passages:
    for item in items:
        values=by_passage[p['passage_id']][item]
        near(p[item+'_mean'],statistics.mean(values))
        near(p[item+'_n'],len(values))
        near(p[item+'_sd'],statistics.stdev(values))
for r in read('data/derived/rq1b_correlations.csv'):
    subset=[p for p in passages if p['language']==r['language'] and (r['source']=='pooled' or p['actual_source']==r['source'])]
    x=[float(p[r['feature']+'_mean']) for p in subset]; y=[float(p['llm_style_mean']) for p in subset]
    near(r['spearman_rho'],rho(x,y)); near(r['n_passages'],len(subset))
by_reader = defaultdict(lambda: defaultdict(list))
for row in ratings:
    if row['assigned_label'] == 'no_label' and row['llm_style']:
        by_reader[row['reader_id']][row['actual_source']].append(float(row['llm_style']))
source_means_by_use = defaultdict(list)
source_scores_by_use = defaultdict(list)
for reader in read('data/raw/Group6_P4_synthetic_readers.csv'):
    by_source = by_reader.get(reader['reader_id'], {})
    if 'human' in by_source and 'qwen' in by_source:
        means = (statistics.mean(by_source['human']), statistics.mean(by_source['qwen']))
        key = (reader['language'], reader['ai_awareness_use_profile'])
        source_means_by_use[key].append(means)
        source_scores_by_use[key].append(by_source)
use_rows = read('data/derived/exploratory_personal_llm_use.csv')
keys = [(row['language'], row['ai_awareness_use_profile']) for row in use_rows]
assert len(keys) == len(set(keys)) == 10 and set(keys) == set(source_means_by_use)
for row, key in zip(use_rows, keys):
    human, qwen = zip(*source_means_by_use[key])
    gaps = [q - h for h, q in zip(human, qwen)]
    near(row['n'], len(gaps))
    near(row['human_style_mean'], statistics.mean(human))
    near(row['qwen_style_mean'], statistics.mean(qwen))
    near(row['mean'], statistics.mean(gaps))
    near(row['sd'], statistics.stdev(gaps))
agreement_rows = read('data/derived/exploratory_source_agreement.csv')
expected_keys = {(language, profile) for language, profile in source_scores_by_use
                 if profile in {'aware_never_used', 'daily'}}
found_keys = [(row['language'], row['ai_awareness_use_profile']) for row in agreement_rows]
assert len(found_keys) == len(set(found_keys)) == len(expected_keys) and set(found_keys) == expected_keys
for row, key in zip(agreement_rows, found_keys):
    readers = source_scores_by_use[key]
    near(row['n'], len(readers))
    shares = {}
    for source in ('human', 'qwen'):
        scores = [reader[source] for reader in readers]
        shares[source] = [statistics.mean(sum(test(v) for v in values)/len(values) for values in scores)
                          for test in (lambda v: v < 3, lambda v: v == 3, lambda v: v > 3)]
    human_low, human_middle, human_high = shares['human']
    _, qwen_middle, qwen_high = shares['qwen']
    near(row['no_decision'], (human_middle + qwen_middle)/2)
    near(row['human_flag'], human_high/(1-human_middle))
    near(row['qwen_flag'], qwen_high/(1-qwen_middle))
    near(row['matched_source'], (human_low + qwen_high)/(2-human_middle-qwen_middle))
for r in read('data/derived/raw_item_descriptives.csv'):
    subset=[p[r['variable']] for p in ratings if p['language']==r['language']]
    values=[float(v) for v in subset if v]
    near(r['n'],len(values));near(r['missing'],len(subset)-len(values))
    near(r['mean'],statistics.mean(values));near(r['sd'],statistics.stdev(values))
print('PASS: raw-data passage means, counts, SDs, all 24 feature correlations, all ten personal-use group counts, source means, gaps and gap SDs, source-agreement rates, item counts and descriptives.')
