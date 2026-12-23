let default (mbrowse : Mbrowse_gopcaml.t) =
  Mbrowse_gopcaml.leaf_node mbrowse |> Mbrowse_gopcaml.node_loc

let move_down (mbrowse : Mbrowse_gopcaml.t) =
  let exception Found of Mbrowse_gopcaml.node in
  match
    Mbrowse_gopcaml.fold_node
      (fun node () -> raise (Found node))
      (Mbrowse_gopcaml.leaf_node mbrowse)
      ()
  with
  | () -> default mbrowse
  | exception Found node -> Mbrowse_gopcaml.node_loc node

let move_up (mbrowse : Mbrowse_gopcaml.t) =
  match mbrowse with
  | _ :: n :: _ -> Mbrowse_gopcaml.node_loc n
  | _ -> default mbrowse

(** Whether [node1] and [node2] are the same node of the same tree.

    Payloads are compared physically: [fold_node] builds children that share the
    parsetree values of their parent, so this is cheap and precise (two
    textually identical sub-expressions at different places are not equal).
    Structural equality would also be wrong on [Abstract], which holds a
    closure.

    Parts of some nodes are allocated during the fold, and so are fresh at each
    fold: the closure of [Abstract], the polymorphic variant of [Record_field],
    the [type_constraint] of [Constraint]. Those are compared through their
    other components or their location instead. *)
let equal (node1 : Mbrowse_gopcaml.node) (node2 : Mbrowse_gopcaml.node) =
  let same_loc l1 l2 = Location_aux.compare l1 l2 = 0 in
  match (node1, node2) with
  | Dummy, Dummy -> true
  | Expression x, Expression y -> x == y
  | Pattern x, Pattern y -> x == y
  | Case x, Case y -> x == y
  | Class_expr x, Class_expr y -> x == y
  | Class_structure x, Class_structure y -> x == y
  | Class_field x, Class_field y -> x == y
  | Class_field_kind x, Class_field_kind y -> x == y
  | Module_expr x, Module_expr y -> x == y
  | Structure x, Structure y -> x == y
  | Signature x, Signature y -> x == y
  | Structure_item x, Structure_item y -> x == y
  | Signature_item x, Signature_item y -> x == y
  | Module_binding x, Module_binding y -> x == y
  | Value_binding x, Value_binding y -> x == y
  | Module_type x, Module_type y -> x == y
  | Module_declaration x, Module_declaration y -> x == y
  | Module_type_declaration x, Module_type_declaration y -> x == y
  | With_constraint x, With_constraint y -> x == y
  | Core_type x, Core_type y -> x == y
  | Package_type x, Package_type y -> x == y
  | Row_field x, Row_field y -> x == y
  | Value_description x, Value_description y -> x == y
  | Type_declaration x, Type_declaration y -> x == y
  | Type_extension x, Type_extension y -> x == y
  | Extension_constructor x, Extension_constructor y -> x == y
  | Label_declaration x, Label_declaration y -> x == y
  | Constructor_declaration x, Constructor_declaration y -> x == y
  | Class_type x, Class_type y -> x == y
  | Class_signature x, Class_signature y -> x == y
  | Class_type_field x, Class_type_field y -> x == y
  | Class_declaration x, Class_declaration y -> x == y
  | Class_description x, Class_description y -> x == y
  | Class_type_declaration x, Class_type_declaration y -> x == y
  | Binding_op x, Binding_op y -> x == y
  | Include_description x, Include_description y -> x == y
  | Include_declaration x, Include_declaration y -> x == y
  | Open_description x, Open_description y -> x == y
  | Open_declaration x, Open_declaration y -> x == y
  | Method_call (e1, m1), Method_call (e2, m2) -> e1 == e2 && m1 == m2
  | Record_field (o1, l1), Record_field (o2, l2) -> (
    l1 == l2
    &&
    match (o1, o2) with
    | `Expression e1, `Expression e2 -> e1 == e2
    | `Pattern p1, `Pattern p2 -> p1 == p2
    | _ -> false)
  | Module_binding_name x, Module_binding_name y -> x == y
  | Module_declaration_name x, Module_declaration_name y -> x == y
  | Module_type_declaration_name x, Module_type_declaration_name y -> x == y
  | Class_declaration_name x, Class_declaration_name y -> x == y
  | Class_type_declaration_name x, Class_type_declaration_name y -> x == y
  | Class_description_name x, Class_description_name y -> x == y
  | Class_field_name x, Class_field_name y -> x == y
  | Exp_new_class_name x, Exp_new_class_name y -> x == y
  | Extension x, Extension y -> x == y
  | Constraint (e1, _, l1), Constraint (e2, _, l2) -> e1 == e2 && same_loc l1 l2
  | Hole l1, Hole l2 -> same_loc l1 l2
  | Abstract (l1, _), Abstract (l2, _) -> same_loc l1 l2
  | _ -> false

let move_next (mbrowse : Mbrowse_gopcaml.t) =
  match mbrowse with
  | child :: parent :: _ -> (
    let exception Found of Mbrowse_gopcaml.node in
    match
      Mbrowse_gopcaml.fold_node
        (fun node was_same ->
          if was_same then raise (Found node) else equal node child)
        parent false
    with
    | _ -> default mbrowse
    | exception Found node -> Mbrowse_gopcaml.node_loc node)
  | _ -> default mbrowse

let move_previous (mbrowse : Mbrowse_gopcaml.t) =
  match mbrowse with
  | child :: parent :: _ -> (
    let exception Found of Mbrowse_gopcaml.node in
    match
      Mbrowse_gopcaml.fold_node
        (fun node previous_node ->
          if equal node child then
            match previous_node with
            | None -> None
            | Some node -> raise (Found node)
          else Some node)
        parent None
    with
    | _ -> default mbrowse
    | exception Found node -> Mbrowse_gopcaml.node_loc node)
  | _ -> default mbrowse

let move (direction : [ `Down | `Next | `Previous | `Up ])
    (mbrowse : Mbrowse_gopcaml.t) =
  match direction with
  | `Next -> move_next mbrowse
  | `Down -> move_down mbrowse
  | `Up -> move_up mbrowse
  | `Previous -> move_previous mbrowse
