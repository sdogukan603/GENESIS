import csv, sys
rows = list(csv.DictReader(open(sys.argv[1])))
rows = rows[len(rows) // 2:]                      # skip the start-up half
step = [int(r["step"]) for r in rows]
cd = [float(r["cd"]) for r in rows]
cl = [float(r["cl"]) for r in rows]
mean = sum(cl) / len(cl)
up = [step[i-1] + (step[i] - step[i-1]) * (mean - cl[i-1]) / (cl[i] - cl[i-1])
      for i in range(1, len(cl)) if cl[i-1] < mean <= cl[i]]
period = (up[-1] - up[0]) / (len(up) - 1)
D, U = float(sys.argv[2]) if len(sys.argv) > 2 else 32, 0.06
print(f"mean Cd      = {sum(cd)/len(cd):.4f}")
print(f"Cl amplitude = {(max(cl)-min(cl))/2:.4f}")
print(f"St           = {D/(U*period):.4f}  ({len(up)-1} periods)")
