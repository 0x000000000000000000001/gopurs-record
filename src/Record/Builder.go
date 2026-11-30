package Record_Builder

import "gopurs/output/gopurs_runtime"

func CopyRecord(r gopurs_runtime.Value) gopurs_runtime.Value {
	m := gopurs_runtime.RecordToMap(r)
	m2 := make(map[string]gopurs_runtime.Value, len(m))
	for k, v := range m {
		m2[k] = v
	}
	return gopurs_runtime.Record(m2)
}

func mutableMap(r gopurs_runtime.Value) (map[string]gopurs_runtime.Value, bool) {
	if r.Type == gopurs_runtime.TypeRecord && r.UnsafePtr != nil {
		return *(*map[string]gopurs_runtime.Value)(r.UnsafePtr), true
	}
	return gopurs_runtime.RecordToMap(r), false
}

func UnsafeInsert(l string, a gopurs_runtime.Value, r gopurs_runtime.Value) gopurs_runtime.Value {
	m, inPlace := mutableMap(r)
	m[l] = a
	if inPlace {
		return r
	}
	return gopurs_runtime.Record(m)
}

func UnsafeModify(l string, f gopurs_runtime.Value, r gopurs_runtime.Value) gopurs_runtime.Value {
	m, inPlace := mutableMap(r)
	m[l] = gopurs_runtime.Apply(f, m[l])
	if inPlace {
		return r
	}
	return gopurs_runtime.Record(m)
}

func UnsafeDelete(l string, r gopurs_runtime.Value) gopurs_runtime.Value {
	m, inPlace := mutableMap(r)
	delete(m, l)
	if inPlace {
		return r
	}
	return gopurs_runtime.Record(m)
}

func UnsafeRename(l1 string, l2 string, r gopurs_runtime.Value) gopurs_runtime.Value {
	m, inPlace := mutableMap(r)
	m[l2] = m[l1]
	delete(m, l1)
	if inPlace {
		return r
	}
	return gopurs_runtime.Record(m)
}
