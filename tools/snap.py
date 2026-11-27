import pickle
def save(m, fn):
    c = m.cpu; rd, wr = c.rd, c.wr
    c.rd = c.wr = None
    pickle.dump(m, open(fn, 'wb'))
    c.rd, c.wr = rd, wr
def restore(fn):
    m = pickle.load(open(fn, 'rb'))
    m.cpu.rd = m.read; m.cpu.wr = m.write; m.cpu.bus = m
    return m
