package union

import "gopurs/output/gopurs_runtime"

// Dynamic open-row record union requires gopurs_runtime record primitives.
func _UnsafeUnionFn(r1, r2 gopurs_runtime.Value) gopurs_runtime.Value {
	m1 := gopurs_runtime.RecordToMap(r1)
	m2 := gopurs_runtime.RecordToMap(r2)
	m3 := make(map[string]gopurs_runtime.Value, len(m1)+len(m2))
	for k, v := range m2 {
		m3[k] = v
	}
	for k, v := range m1 {
		m3[k] = v
	}
	return gopurs_runtime.Record(m3)
}
