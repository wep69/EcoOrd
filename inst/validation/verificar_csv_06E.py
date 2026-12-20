"""Independent test of CSV specification; not a test of R implementation."""
import csv, io, json, math, struct, random
rng = random.Random(20261215)
nums = [0.0, -0.0, 1e-310, 1e308, -0.0145678901234567, 1e-9]
for _ in range(2000):
    x = struct.unpack('>d', rng.getrandbits(64).to_bytes(8,'big'))[0]
    if math.isfinite(x): nums.append(x)
result = {}
for locale, sep, dec in [('international', ',', '.'), ('br',';',',')]:
    stream = io.StringIO(newline='')
    w = csv.writer(stream, delimiter=sep, lineterminator='\r\n')
    w.writerow(['id','value'])
    ids = ['001', 'ação; A,B', 'aspas "e"', 'A\nB']
    for i,x in enumerate(nums): w.writerow([ids[i%len(ids)],format(x,'.17g').replace('.',dec)])
    stream.seek(0); rows=list(csv.reader(stream,delimiter=sep))[1:]
    exact = sum(struct.pack('>d',float(row[1].replace(dec,'.')))==struct.pack('>d',x) for row,x in zip(rows,nums))
    assert exact==len(nums) and all(r[0]==ids[i%len(ids)] for i,r in enumerate(rows))
    result[locale]={'tested':len(nums),'binary64_exact':exact,'identifiers_preserved':True}
print(json.dumps({'scope':'Python independent CSV specification, not R exporter', 'results':result},indent=2))
