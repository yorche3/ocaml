(** Sorting operations return [None] for absent input and [Some values] for a
    present sequence. They do not mutate their input. *)
val quick_sort : int list option -> int list option
val merge_sort : int list option -> int list option
val heap_sort : int list option -> int list option
val red_black_tree_sort : int list option -> int list option

(** Test surface: [heap_build] builds a max-heap in the supplied test buffer. *)
val heap_build : int array -> unit

(** [sift_down arr n root] returns [None] without mutation unless
    [0 <= root < n <= Array.length arr]; otherwise it repairs the active heap
    prefix and returns [Some arr]. *)
val sift_down : int array -> int -> int -> int array option

type rb_color = Red | Black

(** Read-only structural view of a node; [None] denotes a black NIL leaf. *)
type rb_node = {
  key : int;
  count : int;
  color : rb_color;
  left : rb_node option;
  right : rb_node option;
}

type rb_tree

(** Test surface: trees are persistent; insertion returns the repaired tree
    with a black root. *)
val rb_empty : unit -> rb_tree
val rb_insert : rb_tree -> int -> rb_tree
val rb_to_sequence : rb_tree -> int list
val rb_root : rb_tree -> rb_node option
