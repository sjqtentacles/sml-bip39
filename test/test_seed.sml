(* test_seed.sml -- PBKDF2-HMAC-SHA512 seed derivation against the official
   Trezor English vectors (passphrase "TREZOR"), plus the canonical empty-
   passphrase vector. *)

structure SeedTests =
struct
  open Support

  fun run () =
    let
      val () = Harness.section "mnemonicToSeed (Trezor passphrase)"
      val () =
        List.app
          (fn {mnemonic, seed, ...} =>
             Harness.checkString
               ("seed of: " ^ String.substring (mnemonic, 0, 12) ^ "...")
               (seed, B.mnemonicToSeedHex {mnemonic = mnemonic, passphrase = trezor}))
          vectors

      val () = Harness.section "mnemonicToSeed (empty passphrase)"
      (* Canonical BIP-39 example: the all-"abandon"/about mnemonic with an
         empty passphrase. *)
      val abandon =
        "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"
      val () =
        Harness.checkString "abandon... empty passphrase"
          ("5eb00bbddcf069084889a8ab9155568165f5c453ccb85e70811aaed6f6da5fc19a5ac40b389cd370d086206dec8aa6c43daea6690f20ad3d8d48b2d2ce9e38e4",
           B.mnemonicToSeedHex {mnemonic = abandon, passphrase = ""})

      val () = Harness.section "white space between words does not change the seed"
      fun respell (sep, w) = String.concatWith sep (String.tokens (fn c => c = #" ") w)
      val spellings =
        [ ("trailing newline", abandon ^ "\n")
        , ("leading and trailing spaces", "  " ^ abandon ^ " ")
        , ("doubled spaces", respell ("  ", abandon))
        , ("tabs and CRLF", respell ("\t", abandon) ^ "\r\n") ]
      val () =
        List.app
          (fn (name, m) =>
             ( Harness.checkString (name ^ ": normalize") (abandon, B.normalize m)
             ; Harness.checkBool (name ^ ": valid, with the canonical seed")
                 (true,
                  B.isValid m
                  andalso B.mnemonicToSeedHex {mnemonic = m, passphrase = ""}
                          = B.mnemonicToSeedHex {mnemonic = abandon, passphrase = ""}) ))
          spellings
      val () = Harness.checkString "normalize of nothing but separators"
                 ("", B.normalize " \t\r\n")
      (* the README's way back to the seed of an earlier version *)
      val () = Harness.checkString "old seed of a phrase with a trailing newline"
                 ("73858aef977b8105",
                  String.substring
                    (Base16.encode
                       (Pbkdf2.pbkdf2Sha512
                          {password = abandon ^ "\n", salt = "mnemonic" ^ "",
                           iters = 2048, dkLen = 64}), 0, 16))
      (* the passphrase is significant byte for byte *)
      val () = Harness.checkBool "passphrase white space is kept" (true,
                 B.mnemonicToSeed {mnemonic = abandon, passphrase = "a"}
                 <> B.mnemonicToSeed {mnemonic = abandon, passphrase = "a "})

      val () = Harness.section "mnemonicToSeed returns 64 raw bytes"
      val () =
        Harness.checkInt "seed length is 64 bytes"
          (64, String.size (B.mnemonicToSeed {mnemonic = abandon, passphrase = ""}))
    in
      ()
    end
end
