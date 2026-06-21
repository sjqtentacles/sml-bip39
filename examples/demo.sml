(* sml-bip39 demo: walk a fixed entropy through the full BIP-39 pipeline -
   entropy -> mnemonic -> (round-trip back to entropy) -> seed - then show a
   second mnemonic with the canonical "TREZOR" passphrase. Output is printed. *)

fun toHex s =
  String.concat
    (List.map
       (fn c =>
          let val n = ord c
              fun d n = String.sub ("0123456789abcdef", n)
          in String.implode [d (n div 16), d (n mod 16)] end)
       (explode s))

fun line s = print (s ^ "\n")

val () = line "sml-bip39 demo"
val () = line "=============="

(* A 128-bit entropy (16 bytes) in hex. *)
val entropyHex = "0c1e24e5917779d297e14d45f14e1a1a"
val mnemonic   = Bip39.entropyHexToMnemonic entropyHex

val () = line ("entropy (hex)   : " ^ entropyHex)
val () = line ("mnemonic        : " ^ mnemonic)
val () =
  line ("round-trips     : " ^
        (case Bip39.mnemonicToEntropyHex mnemonic of
           SOME h => Bool.toString (h = entropyHex)
         | NONE => "false"))
val () = line ("isValid         : " ^ Bool.toString (Bip39.isValid mnemonic))

val seed = Bip39.mnemonicToSeedHex {mnemonic = mnemonic, passphrase = ""}
val () = line ("seed (no pass)  : " ^ seed)

val () = line ""
val () = line "Official Trezor vector (entropy 00000000000000000000000000000000):"
val m0 = Bip39.entropyHexToMnemonic "00000000000000000000000000000000"
val () = line ("  mnemonic      : " ^ m0)
val () =
  line ("  seed (TREZOR) : " ^
        Bip39.mnemonicToSeedHex {mnemonic = m0, passphrase = "TREZOR"})
