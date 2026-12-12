# IEEE123-derived scalar-equivalent feeder

125 model buses, 124 modeled branches. The exact lineData matches BOTH the V5S1_OriginalS2_V7S3 input fixture and the last formal IEEE123 trial archive, element for element. Fixed sourcePool/sourceNodes and the M=35/45/55/65 monitored-bus sets were extracted from the archived formal MAT records to preserve the original benchmark.

**These are INTERNAL indices, not original OpenDSS/Visio bus labels.** Before making topology overlays with external bus names, provide the original `bus_map.csv` exported by `pub_prepare_ieee123`; never infer the bus labels from the indices.

This is an IEEE123-feeder-derived 125-bus single-phase series-impedance equivalent, NOT the full unbalanced three-phase feeder.
