(*----------------------------------------------------------------------------
  Copyright (c) 2017 Inhabited Type LLC.

  All rights reserved.

  Redistribution and use in source and binary forms, with or without
  modification, are permitted provided that the following conditions are met:

  1. Redistributions of source code must retain the above copyright notice, this
  list of conditions and the following disclaimer.

  2. Redistributions in binary form must reproduce the above copyright notice,
  this list of conditions and the following disclaimer in the documentation
  and/or other materials provided with the distribution.

  3. Neither the name of the author nor the names of his contributors may be
  used to endorse or promote products derived from this software without
  specific prior written permission.

  THIS SOFTWARE IS PROVIDED BY THE CONTRIBUTORS ``AS IS'' AND ANY EXPRESS OR
  IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF
  MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO
  EVENT SHALL THE AUTHORS OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
  INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
  PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
  LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
  NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
  EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
  ----------------------------------------------------------------------------*)

(** Header Fields

    Each header field consists of a case-insensitive {b field name} and a
    {b field value}. The order in which header fields
    {i with differing field names} are received is not significant. However, it
    is good practice to send header fields that contain control data first so
    that implementations can decide when not to handle a message as early as
    possible.

    A sender MUST NOT generate multiple header fields with the same field name
    in a message unless either the entire field value for that header field is
    defined as a comma-separated list or the header field is a well-known
    exception, e.g., [Set-Cookie].

    A recipient MAY combine multiple header fields with the same field name into
    one "field-name: field-value" pair, without changing the semantics of the
    message, by appending each subsequent field value to the combined field
    value in order, separated by a comma.
    {i The order in which header fields with the same field name are received is
       therefore significant to the interpretation of the combined field value};
    a proxy MUST NOT change the order of these field values when forwarding a
    message.

    {i Note.} Unless otherwise specified, all operations preserve header field
    order and all reference to equality on names is assumed to be
    case-insensitive.

    See {{:https://tools.ietf.org/html/rfc7230#section-3.2} RFC7230§3.2} for
    more details. *)

type t
(** A header section: a list of fields in order. *)

type name = string
(** A field name. Compared case-insensitively. *)

type value = string
(** A field value. *)

val ci_equal : string -> string -> bool
(** Case-insensitive equality for testing header names or values *)

val empty : t
(** [empty] has no fields. *)

val singleton : name * value -> t
(** [singleton (name, value)] has one field. *)

val of_list : (name * value) list -> t
(** [of_list fields] has [fields], in the order of the list. *)

val of_rev_list : (name * value) list -> t
(** [of_rev_list fields] has [fields], last field first in the list. It does
    not copy the list. *)

val to_list : t -> (name * value) list
(** [to_list t] is the fields of [t], in order. *)

val to_rev_list : t -> (name * value) list
(** [to_rev_list t] is the fields of [t], last field first. It does not copy
    the list. *)

val add : t -> name -> value -> t
(** [add t name value] adds the field [name: value] after the fields of [t]. *)

val add_unless_exists : t -> name -> value -> t
(** [add_unless_exists t name value] is [add t name value] if [t] has no
    field [name], and [t] otherwise. *)

val add_list : t -> (name * value) list -> t
(** [add_list t fields] adds [fields] after the fields of [t], in the order
    of the list. *)

val add_multi : t -> (name * value list) list -> t
(** [add_multi t fields] adds, for each [(name, values)] of [fields] in
    order, one field [name] per value, in order. *)

val remove : t -> name -> t
(** [remove t name] removes every field [name]. *)

val replace : t -> name -> value -> t
(** [replace t name value] gives [value] to the last field [name] and removes
    the other fields [name]. If [t] has no field [name], it is [t]. *)

val mem : t -> name -> bool
(** [mem t name] is [true] if [t] has a field [name]. *)

val get : t -> name -> value option
(** [get t name] is the value of the last field [name], or [None]. Use
    {!get_multi} for a field that can occur more than once. *)

val get_exn : t -> name -> value
(** [get_exn t name] is [get t name] without the option. It raises
    [Not_found] if [t] has no field [name]. *)

val get_multi : t -> name -> value list
(** [get_multi t name] is the values of every field [name], in order. *)

val iter : f:(name -> value -> unit) -> t -> unit
(** [iter ~f t] calls [f name value] for each field of [t], in order. *)

val fold : f:(name -> value -> 'a -> 'a) -> init:'a -> t -> 'a
(** [fold ~f ~init t] folds [f] over the fields of [t], in order. *)

val to_string : t -> string
(** [to_string t] is [t] as in a message: one [name: value\r\n] line per
    field, in order, then an empty line. *)

val pp_hum : Format.formatter -> t -> unit
[@@ocaml.toplevel_printer]
(** [pp_hum] prints the fields in order, for debugging. *)
