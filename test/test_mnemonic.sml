(* test_mnemonic.sml -- entropy <-> mnemonic round-trips against the official
   Trezor English vectors, plus checksum/word/length validation. *)

structure MnemonicTests =
struct
  open Support

  fun run () =
    let
      val () = Harness.section "entropyToMnemonic (official vectors)"
      val () =
        List.app
          (fn {entropy, mnemonic, ...} =>
             Harness.checkString
               ("entropy " ^ entropy ^ " -> mnemonic")
               (mnemonic, B.entropyHexToMnemonic entropy))
          vectors

      val () = Harness.section "mnemonicToEntropy (official vectors)"
      val () =
        List.app
          (fn {entropy, mnemonic, ...} =>
             checkOpt
               ("mnemonic -> entropy " ^ entropy)
               (SOME entropy, B.mnemonicToEntropyHex mnemonic))
          vectors

      val () = Harness.section "isValid (official vectors all valid)"
      val () =
        List.app
          (fn {mnemonic, ...} =>
             Harness.checkBool ("isValid: " ^ String.substring (mnemonic, 0, 12) ^ "...")
               (true, B.isValid mnemonic))
          vectors

      val () = Harness.section "validation: rejects bad input"
      (* Wrong checksum: flip the last word of a valid 12-word mnemonic. *)
      val badChecksum =
        "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon"
      val () = Harness.checkBool "bad checksum -> invalid" (false, B.isValid badChecksum)
      val () = checkOpt "bad checksum -> NONE" (NONE, B.mnemonicToEntropy badChecksum)

      (* Word not in the list. *)
      val badWord =
        "zzzz winner thank year wave sausage worth useful legal winner thank yellow"
      val () = Harness.checkBool "unknown word -> invalid" (false, B.isValid badWord)
      val () = checkOpt "unknown word -> NONE" (NONE, B.mnemonicToEntropy badWord)

      (* Wrong word count (13 words). *)
      val badCount =
        "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
      val () = Harness.checkBool "wrong word count -> invalid" (false, B.isValid badCount)

      (* Empty string. *)
      val () = Harness.checkBool "empty -> invalid" (false, B.isValid "")

      val () = Harness.section "validation: InvalidEntropy on bad lengths"
      (* 15 bytes is not a valid entropy size. *)
      val () = Harness.checkRaises "15-byte entropy raises"
                 (fn () => B.entropyToMnemonic (String.implode (List.tabulate (15, fn _ => #"\000"))))
      val () = Harness.checkRaises "empty entropy raises"
                 (fn () => B.entropyToMnemonic "")
    in
      ()
    end
end
