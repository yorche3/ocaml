(** Ordenamientos por comparación del módulo 08 (spec [08_Efficient_Sort.md]).

    Contrato: una entrada ausente ([None]) devuelve ausencia; una entrada vacía devuelve una
    secuencia vacía presente. Sin excepciones para validar las entradas.

    Adaptación declarada (F5, V2 funcional): las secuencias públicas son [int list], inmutables,
    así que las cuatro operaciones devuelven una lista nueva y **no** mutan su entrada. Cada
    algoritmo conserva su estrategia:

    - [quick_sort]: tres grupos (menor, igual, mayor) sobre la lista, según la guía §3.3. El
      grupo igual no se ordena y conserva todas sus apariciones. Pivote obtenido por recorrido
      al medio: [O(n)] por nivel, no acceso indexado constante.
    - [merge_sort]: división a la mitad y fusión con acumulador invertido (§4.2), que es de cola.
      Estable: la izquierda gana en igualdad.
    - [heap_sort]: buffer mutable local ([int array]) para el max-heap plano, con [sift_down]
      iterativo; el buffer no se expone y la entrada no se toca.
    - [red_black_tree_sort]: LLRB persistente (§6.1). Cada inserción reconstruye [O(log d)] nodos
      y comparte los subárboles; la emisión usa un acumulador con [::] sobre el recorrido
      derecha-nodo-izquierda (§6.4) y cuesta [Θ(n)].

    Costes: quick [O(n log n)] en promedio y [O(n^2)] en el peor caso, con partición lineal por
    nivel; merge [O(n log n)] en todos los casos con buffer auxiliar [O(n)]; heap [O(n log n)]
    con [O(1)] auxiliar sobre el buffer local y construcción bottom-up [O(n)]; árbol
    [O(n log(d + 1))] de construcción y [Θ(n)] de emisión.

    La superficie de prueba ([heap_build], [sift_down], [rb_empty]/[rb_insert]/[rb_to_sequence]/
    [rb_root]) no es API de dominio adicional: existe para verificar las invariantes del heap y
    del árbol desde [test/]. *)

(* ===== Quick Sort: tres grupos sobre listas inmutables ===== *)

(* Pivote por recorrido al medio: O(n) por llamada, sin acceso indexado constante. *)
let midpoint_value values =
  let rec nth i = function
    | [] -> assert false
    | x :: _ when i = 0 -> x
    | _ :: rest -> nth (i - 1) rest
  in
  nth (List.length values / 2) values

let rec quick_sort_list values =
  match values with
  | [] | [ _ ] -> values
  | _ ->
      let pivot = midpoint_value values in
      let less, equal, greater =
        List.fold_left
          (fun (less, equal, greater) value ->
            if value < pivot then (value :: less, equal, greater)
            else if value > pivot then (less, equal, value :: greater)
            else (less, value :: equal, greater))
          ([], [], []) values
      in
      let less = List.rev less in
      let equal = List.rev equal in
      let greater = List.rev greater in
      (* Los intervalos de valores no se solapan: concatenar no reordena nada. *)
      List.concat [ quick_sort_list less; equal; quick_sort_list greater ]

let quick_sort = function
  | None -> None
  | Some values -> Some (quick_sort_list values)

(* ===== Merge Sort: división a la mitad y fusión con acumulador invertido ===== *)

let rec take first = function
  | _ when first <= 0 -> []
  | [] -> []
  | x :: rest -> x :: take (first - 1) rest

let rec drop first values =
  if first <= 0 then values
  else
    match values with [] -> [] | _ :: rest -> drop (first - 1) rest

(* Acumula en orden inverso y vuelca al final: fusión de cola y estable. *)
let merge_lists left right =
  let rec go acc left right =
    match (left, right) with
    | [], rest -> List.rev_append acc rest
    | _, [] -> List.rev_append acc left
    | x :: xs, y :: ys ->
        if x <= y then go (x :: acc) xs right else go (y :: acc) left ys
  in
  go [] left right

let rec merge_sort_list values =
  match values with
  | [] | [ _ ] -> values
  | _ ->
      let half = List.length values / 2 in
      let left = take half values in
      let right = drop half values in
      merge_lists (merge_sort_list left) (merge_sort_list right)

let merge_sort = function
  | None -> None
  | Some values -> Some (merge_sort_list values)

(* ===== Heap Sort: max-heap plano en un buffer local ===== *)

(* Sift-down iterativo; requiere [0 <= root < n <= Array.length arr]. *)
let sift_down_impl arr n root =
  let rec loop current =
    let half = n / 2 in
    if current < half then begin
      let left = (2 * current) + 1 in
      let largest = ref current in
      if arr.(left) > arr.(!largest) then largest := left;
      if left + 1 < n && arr.(left + 1) > arr.(!largest) then largest := left + 1;
      if !largest <> current then begin
        let top = arr.(current) in
        arr.(current) <- arr.(!largest);
        arr.(!largest) <- top;
        loop !largest
      end
    end
  in
  loop root

(* Construcción bottom-up: O(n) sobre el buffer recibido. *)
let heap_build arr =
  let n = Array.length arr in
  for i = (n / 2) - 1 downto 0 do
    sift_down_impl arr n i
  done

let sift_down arr n root =
  if n <= 0 || n > Array.length arr || root < 0 || root >= n then None
  else begin
    sift_down_impl arr n root;
    Some arr
  end

let heap_sort = function
  | None -> None
  | Some values ->
      let arr = Array.of_list values in
      let n = Array.length arr in
      heap_build arr;
      for last = n - 1 downto 1 do
        let top = arr.(0) in
        arr.(0) <- arr.(last);
        arr.(last) <- top;
        sift_down_impl arr last 0
      done;
      Some (Array.to_list arr)

(* ===== Red-Black Tree Sort: LLRB persistente ===== *)

type rb_color = Red | Black

type rb_node = {
  key : int;
  count : int;
  color : rb_color;
  left : rb_node option;
  right : rb_node option;
}

type rb_tree = rb_node option

let is_red = function Some node -> node.color = Red | None -> false

let opposite = function Red -> Black | Black -> Red

(* Rotación izquierda persistente: reconstruye dos nodos y comparte a, b y c. *)
let rotate_left tree =
  match tree with
  | Some node -> (
      match node.right with
      | Some child ->
          Some
            {
              key = child.key;
              count = child.count;
              color = node.color;
              left =
                Some
                  {
                    key = node.key;
                    count = node.count;
                    color = Red;
                    left = node.left;
                    right = child.left;
                  };
              right = child.right;
            }
      | None -> tree)
  | None -> tree

(* Rotación derecha persistente. *)
let rotate_right tree =
  match tree with
  | Some node -> (
      match node.left with
      | Some child ->
          Some
            {
              key = child.key;
              count = child.count;
              color = node.color;
              left = child.left;
              right =
                Some
                  {
                    key = node.key;
                    count = node.count;
                    color = Red;
                    left = child.right;
                    right = node.right;
                  };
            }
      | None -> tree)
  | None -> tree

(* Cambio de colores persistente: el nodo y sus dos hijos rojos. *)
let flip_colors tree =
  match tree with
  | Some node -> (
      match (node.left, node.right) with
      | Some left, Some right ->
          Some
            {
              key = node.key;
              count = node.count;
              color = opposite node.color;
              left = Some { left with color = opposite left.color };
              right = Some { right with color = opposite right.color };
            }
      | _ -> tree)
  | None -> tree

let new_leaf value =
  Some { key = value; count = 1; color = Red; left = None; right = None }

(* Inserción persistente: reconstruye el camino y aplica las tres reglas en orden. *)
let rec insert_persistent tree value =
  match tree with
  | None -> new_leaf value
  | Some node ->
      let h =
        if value < node.key then Some { node with left = insert_persistent node.left value }
        else if value > node.key then Some { node with right = insert_persistent node.right value }
        else Some { node with count = node.count + 1 }
      in
      let h =
        match h with
        | Some root when is_red root.right && not (is_red root.left) -> rotate_left h
        | _ -> h
      in
      let h =
        match h with
        | Some root -> (
            match root.left with
            | Some left when is_red root.left && is_red left.left -> rotate_right h
            | _ -> h)
        | None -> h
      in
      if is_red (match h with Some root -> root.left | None -> None)
         && is_red (match h with Some root -> root.right | None -> None)
      then flip_colors h
      else h

let blacken = function None -> None | Some node -> Some { node with color = Black }

let rb_empty () = None

let rb_insert tree value = blacken (insert_persistent tree value)

(* Emisión lineal y de cola (§6.4): recorre derecha, nodo e izquierda acumulando con [::],
   lo que deja la lista en orden ascendente sin concatenaciones ni pila extra. *)
let rb_to_sequence tree =
  let rec go acc = function
    | None -> acc
    | Some node ->
        let acc = go acc node.right in
        let acc = ref acc in
        for _ = 1 to node.count do
          acc := node.key :: !acc
        done;
        go !acc node.left
  in
  go [] tree

let rb_root tree = tree

(* Inserta en un LLRB persistente con contador y emite in-order. *)
let red_black_tree_sort = function
  | None -> None
  | Some values ->
      let tree = List.fold_left rb_insert (rb_empty ()) values in
      Some (rb_to_sequence tree)
