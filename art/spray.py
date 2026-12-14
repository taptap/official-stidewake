"""Four vertex seeds per billboard. Bounds enclose the displaced plume."""
from mesh import Mesh
import random
r=random.Random(9117)
m=Mesh()
for i in range(3950):
    seed=(r.uniform(-9,9),r.uniform(-4,6),r.uniform(-23,5))
    m.polygon([seed]*4,'spray',[(0,0),(0,1),(1,1),(1,0)],normal=(0,1,0))
m.save("Spume")
