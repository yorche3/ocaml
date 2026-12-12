let quick_sort _ = None
let merge_sort _ = None
let heap_sort _ = None
let red_black_tree_sort _ = None

let heap_build _ = ()
let sift_down _ _ _ = None

type rb_color = Red | Black

type rb_node = {
  key : int;
  count : int;
  color : rb_color;
  left : rb_node option;
  right : rb_node option;
}

type rb_tree = rb_node option

let rb_empty () = None
let rb_insert _ _ = None
let rb_to_sequence _ = []
let rb_root _ = None
