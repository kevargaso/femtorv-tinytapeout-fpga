word_size = 32      # bits por palabra
num_words = 32      # palabras

num_rw_ports = 1    # puerto de lectura y escritura
num_r_ports  = 1    # puerto de solo lectura
num_w_ports  = 0

tech_name = "sky130"
nominal_corner_only = True
route_supplies = "ring"
check_lvsdrc = True
uniquify = True

output_name = "regfile_32x32"
output_path = "macro/regfile_32x32"
