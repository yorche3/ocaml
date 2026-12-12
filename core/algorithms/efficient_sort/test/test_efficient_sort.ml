(* Casos de 08_Efficient_Sort.md (tabla de 11 filas).

   Adaptación de tipo: la entrada ausente se representa con [None] y la
   colección presente con [Some lista] (la lista es inmutable, así que la
   propiedad de contenedores se verifica por contenido de entrada y salida).
   Los helpers del heap y del árbol son la superficie de prueba de la Vía B. *)

module E = Efficient_sort

let int_list = Alcotest.(list int)
let int_list_option = Alcotest.(option (list int))

let unordered_input = [ 12; 11; 13; 5; 6; 7 ]
let unordered_output = [ 5; 6; 7; 11; 12; 13 ]
let duplicates_input = [ 4; 10; 3; 5; 1; 4 ]
let duplicates_output = [ 1; 3; 4; 4; 5; 10 ]
let all_equal_input = [ 5; 5; 5 ]
let all_equal_output = [ 5; 5; 5 ]
let ascending_input = [ 1; 2; 3; 4; 5 ]
let ascending_output = [ 1; 2; 3; 4; 5 ]
let reverse_input = [ 9; 8; 7; 6; 5; 4 ]
let reverse_output = [ 4; 5; 6; 7; 8; 9 ]
let odd_size_input = [ 3; 1; 2 ]
let odd_size_output = [ 1; 2; 3 ]
let even_size_input = [ 4; 2; 1; 3 ]
let even_size_output = [ 1; 2; 3; 4 ]
let negatives_input = [ 0; -5; 7; -2; 3 ]
let negatives_output = [ -5; -2; 0; 3; 7 ]
let two_descending_input = [ 2; 1 ]
let two_descending_output = [ 1; 2 ]
let two_ascending_input = [ 1; 2 ]
let two_ascending_output = [ 1; 2 ]
let two_equal_input = [ 1; 1 ]
let two_equal_output = [ 1; 1 ]
let repeated_negatives_input = [ -1; 0; -1 ]
let repeated_negatives_output = [ -1; -1; 0 ]
let single_input = [ 1 ]
let single_output = [ 1 ]
let empty_input = []
let empty_output = []

let sort_cases =
  [
    ("unordered sequence", unordered_input, unordered_output);
    ("sequence with duplicates", duplicates_input, duplicates_output);
    ("all equal", all_equal_input, all_equal_output);
    ("ascending", ascending_input, ascending_output);
    ("reverse-ordered sequence", reverse_input, reverse_output);
    ("odd sized sequence", odd_size_input, odd_size_output);
    ("even sized sequence", even_size_input, even_size_output);
    ("sequence with negatives", negatives_input, negatives_output);
    ("two elements descending", two_descending_input, two_descending_output);
    ("two elements ascending", two_ascending_input, two_ascending_output);
    ("two equal elements", two_equal_input, two_equal_output);
    ("repeated negatives", repeated_negatives_input, repeated_negatives_output);
    ("single element", single_input, single_output);
    ("empty", empty_input, empty_output);
  ]

let algorithms =
  [
    ("quick_sort", E.quick_sort);
    ("merge_sort", E.merge_sort);
    ("heap_sort", E.heap_sort);
    ("red_black_tree_sort", E.red_black_tree_sort);
  ]

let run_sort_case name sort (description, standard_input, standard_output) =
  let input_before = List.map (fun x -> x) standard_input in
  let actual = sort (Some standard_input) in
  Alcotest.check int_list_option
    (Printf.sprintf "%s should sort %s" name description)
    (Some standard_output) actual;
  Alcotest.check int_list
    (Printf.sprintf "%s should not mutate input of %s" name description)
    input_before standard_input;
  match actual with
  | Some out ->
      Alcotest.check Alcotest.int
        (Printf.sprintf "%s should preserve length of %s" name description)
        (List.length standard_input) (List.length out)
  | None -> ()

let sorting_tests =
  List.map
    (fun (name, sort) ->
      Alcotest.test_case name `Quick (fun () ->
          List.iter (run_sort_case name sort) sort_cases))
    algorithms

let absent_tests =
  List.map
    (fun (name, sort) ->
      Alcotest.test_case name `Quick (fun () ->
          Alcotest.check int_list_option
            (name ^ " should return absent for absent input")
            None (sort None);
          List.iter
            (fun (label, present) ->
              Alcotest.check int_list_option
                (Printf.sprintf "%s should keep present %s distinct from absent"
                   name label)
                (Some present)
                (sort (Some present)))
            [ ("empty", []); ("[0]", [ 0 ]); ("[-1]", [ -1 ]) ]))
    algorithms

(* Heap *)

let heap_inputs =
  [
    ("even size", [| 4; 2; 1; 3 |]);
    ("odd size", [| 12; 11; 13; 5; 6; 7; 1 |]);
    ("even size with duplicates and negatives", [| -1; 0; -1; 5; 5; -7 |]);
    ("two elements", [| 1; 2 |]);
    ("single element", [| 9 |]);
    ("empty", [||]);
  ]

let heap_property label arr n =
  for i = 0 to n - 1 do
    List.iter
      (fun c ->
        if c < n then
          Alcotest.(check bool)
            (Printf.sprintf "%s: parent %d should be >= child %d" label i c)
            true
            (arr.(i) >= arr.(c)))
      [ (2 * i) + 1; (2 * i) + 2 ]
  done

let sorted_suffix_and_split label arr n =
  let len = Array.length arr in
  for i = n to len - 2 do
    Alcotest.(check bool)
      (Printf.sprintf "%s: suffix should be sorted at %d" label i)
      true
      (arr.(i) <= arr.(i + 1))
  done;
  if n > 0 && n < len then
    for i = 0 to n - 1 do
      Alcotest.(check bool)
        (Printf.sprintf "%s: prefix element %d should be <= suffix" label i)
        true
        (arr.(i) <= arr.(n))
    done

let heap_build_test () =
  List.iter
    (fun (label, standard_input) ->
      let arr = Array.copy standard_input in
      E.heap_build arr;
      heap_property ("build " ^ label) arr (Array.length arr);
      Alcotest.check int_list
        (label ^ ": heap_build should keep the same multiset")
        (List.sort compare (Array.to_list standard_input))
        (List.sort compare (Array.to_list arr)))
    heap_inputs

let heap_extraction_test () =
  List.iter
    (fun (label, standard_input) ->
      let arr = Array.copy standard_input in
      E.heap_build arr;
      let active = ref (Array.length arr) in
      while !active > 1 do
        let last = !active - 1 in
        let top = arr.(0) in
        arr.(0) <- arr.(last);
        arr.(last) <- top;
        active := last;
        (match E.sift_down arr !active 0 with
        | Some repaired ->
            Alcotest.(check bool)
              (label ^ ": sift_down should return the same buffer")
              true (repaired == arr)
        | None ->
            Alcotest.fail (label ^ ": sift_down should accept valid bounds"));
        let step = Printf.sprintf "%s extraction (active=%d)" label !active in
        heap_property step arr !active;
        sorted_suffix_and_split step arr !active
      done;
      Alcotest.check int_list
        (label ^ ": extractions should leave the buffer sorted")
        (List.sort compare (Array.to_list standard_input))
        (Array.to_list arr))
    heap_inputs

let sift_down_invalid_test () =
  List.iter
    (fun (label, n, root) ->
      let standard_input = [| 1; 2; 3 |] in
      let arr = Array.copy standard_input in
      Alcotest.(check bool)
        (label ^ ": sift_down should return absent")
        true
        (E.sift_down arr n root = None);
      Alcotest.check int_list
        (label ^ ": sift_down should not mutate on invalid call")
        (Array.to_list standard_input) (Array.to_list arr))
    [
      ("negative root", 3, -1);
      ("root equal to n", 2, 2);
      ("root beyond n", 3, 5);
      ("n beyond length", 4, 0);
      ("negative n", -1, 0);
    ]

(* Red-black tree *)

let is_black = function
  | Some (n : E.rb_node) -> n.color = E.Black
  | None -> true

let rec black_height label = function
  | None -> 1
  | Some (node : E.rb_node) ->
      if node.color = E.Red then
        Alcotest.(check bool) (label ^ ": no red-red link") true
          (is_black node.left && is_black node.right);
      Alcotest.(check bool) (label ^ ": no red right link") true
        (is_black node.right);
      let l = black_height label node.left in
      let r = black_height label node.right in
      Alcotest.(check int) (label ^ ": equal black height") l r;
      if node.color = E.Black then l + 1 else l

let rec count_sum label lo hi = function
  | None -> 0
  | Some (node : E.rb_node) ->
      Alcotest.(check bool) (label ^ ": count should be positive") true
        (node.count > 0);
      Option.iter
        (fun b ->
          Alcotest.(check bool) (label ^ ": key should exceed ancestor") true
            (node.key > b))
        lo;
      Option.iter
        (fun b ->
          Alcotest.(check bool) (label ^ ": key should be below ancestor") true
            (node.key < b))
        hi;
      count_sum label lo (Some node.key) node.left
      + node.count
      + count_sum label (Some node.key) hi node.right

let check_tree label tree inserted =
  let root = E.rb_root tree in
  Alcotest.(check bool) (label ^ ": root should be black") true (is_black root);
  ignore (black_height label root);
  Alcotest.(check int)
    (label ^ ": counts should sum to insertions")
    (List.length inserted)
    (count_sum label None None root);
  Alcotest.check int_list
    (label ^ ": in-order should equal sorted insertions")
    (List.sort compare inserted)
    (E.rb_to_sequence tree)

let tree_cases =
  [
    ("left rotation", [ 1; 2 ]);
    ("right rotation and colors", [ 3; 2; 1 ]);
    ("combined rotations", [ 3; 1; 2 ]);
    ("propagation", [ 1; 2; 3; 4; 5; 6; 7 ]);
    ("reverse propagation", [ 7; 6; 5; 4; 3; 2; 1 ]);
    ("counters", [ 2; 2; 1; 3; 2 ]);
  ]

let tree_invariants_test () =
  List.iter
    (fun (description, standard_input) ->
      let tree = ref (E.rb_empty ()) in
      check_tree (description ^ " (empty)") !tree [];
      let inserted = ref [] in
      List.iter
        (fun v ->
          let before = E.rb_to_sequence !tree in
          let next = E.rb_insert !tree v in
          Alcotest.check int_list
            (description ^ ": insertion should be persistent")
            before (E.rb_to_sequence !tree);
          tree := next;
          inserted := !inserted @ [ v ];
          check_tree
            (Printf.sprintf "%s after inserting %d" description v)
            !tree !inserted)
        standard_input)
    tree_cases

let tree_counters_test () =
  let tree = List.fold_left E.rb_insert (E.rb_empty ()) [ 2; 2; 1; 3; 2 ] in
  match E.rb_root tree with
  | Some (r : E.rb_node) ->
      Alcotest.(check int) "root key should be 2" 2 r.key;
      Alcotest.(check int) "key 2 should count three insertions" 3 r.count
  | None -> Alcotest.fail "tree with insertions should have a root"

let () =
  Alcotest.run "Efficient_sort"
    [
      ("sorting and ownership", sorting_tests);
      ("absent input", absent_tests);
      ( "heap invariants",
        [
          Alcotest.test_case "build" `Quick heap_build_test;
          Alcotest.test_case "extraction steps" `Quick heap_extraction_test;
          Alcotest.test_case "sift_down invalid calls" `Quick
            sift_down_invalid_test;
        ] );
      ( "red-black invariants",
        [
          Alcotest.test_case "after each insertion" `Quick
            tree_invariants_test;
          Alcotest.test_case "counters" `Quick tree_counters_test;
        ] );
    ]
