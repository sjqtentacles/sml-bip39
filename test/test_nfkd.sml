(* test_nfkd.sml -- Unicode NFKD of the mnemonic and passphrase. The expected
   NFKD strings and the seeds not marked as official come from Python's
   unicodedata (Unicode 16.0.0) and hashlib. *)

structure NfkdTests =
struct
  open Support

  (* name, UTF-8 input, its NFKD *)
  val cases =
    [ ("precomposed letter", "p\195\164ssword",
       "pa\204\136ssword")
    , ("already decomposed", "pa\204\136ssword",
       "pa\204\136ssword")
    , ("compatibility: ligature, full width, superscript, square", "\239\172\129\239\188\161\194\178\227\142\141",
       "fiA2\206\188g")
    , ("longest decomposition, U+FDFA", "\239\183\186",
       "\216\181\217\132\217\137 \216\167\217\132\217\132\217\135 \216\185\217\132\217\138\217\135 \217\136\216\179\217\132\217\133")
    , ("ideographic space", "a\227\128\128b",
       "a b")
    , ("first and last table entries", "\194\160\240\175\168\157",
       " \240\170\152\128")
    , ("Hangul LV and LVT, first and last syllable", "\234\176\128\234\176\129\237\149\156\234\184\128\237\158\163",
       "\225\132\128\225\133\161\225\132\128\225\133\161\225\134\168\225\132\146\225\133\161\225\134\171\225\132\128\225\133\179\225\134\175\225\132\146\225\133\181\225\135\130")
    , ("next to the Hangul block", "\234\175\191\237\158\164",
       "\234\175\191\237\158\164")
    , ("marks sorted by class", "a\204\129\204\163\204\167",
       "a\204\167\204\163\204\129")
    , ("equal classes keep their order", "a\204\129\204\128\204\163\204\130",
       "a\204\163\204\129\204\128\204\130")
    , ("marks sorted across a decomposed letter", "\225\185\169\204\163\225\184\139\204\163",
       "s\204\163\204\163\204\135d\204\163\204\135")
    , ("a starter ends the run", "a\204\129b\204\163",
       "a\204\129b\204\163")
    , ("CGJ (class 0) ends the run", "a\204\129\205\143\204\163",
       "a\204\129\205\143\204\163")
    , ("marks with no base", "\204\129\204\163",
       "\204\163\204\129")
    , ("decomposition into marks only, U+0344", "\205\132\204\163",
       "\204\163\204\136\204\129")
    , ("four-byte characters", "\240\157\144\128\240\157\133\159\240\159\152\128",
       "A\240\157\133\152\240\157\133\165\240\159\152\128")
    , ("unassigned and last codepoints", "\205\184\244\143\191\191",
       "\205\184\244\143\191\191") ]

  val malformed =
    [ ("lone continuation byte", "\128\195\164")
    , ("truncated", "\195\195\164")
    , ("overlong", "\192\160\195\164")
    , ("overlong, three bytes", "\224\130\160\195\164")
    , ("surrogate", "\237\160\128\195\164")
    , ("above U+10FFFF", "\244\144\128\128\195\164")
    , ("byte FF", "\255\195\164")
    , ("Latin-1", "p\228ssword\195\164") ]

  val abandon =
    "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about"

  fun seed (m, p) = B.mnemonicToSeedHex {mnemonic = m, passphrase = p}

  fun run () =
    let
      val () = Harness.section "nfkd"
      val () =
        List.app
          (fn (name, s, expected) =>
             ( Harness.checkString name (toHex expected, toHex (B.nfkd s))
             ; Harness.checkString (name ^ ": idempotent")
                 (toHex expected, toHex (B.nfkd expected)) ))
          cases
      val ascii = String.implode (List.tabulate (128, chr))
      val () = Harness.checkBool "ASCII is unchanged" (true, B.nfkd ascii = ascii)
      val () = Harness.checkString "empty string" ("", B.nfkd "")
      val () =
        List.app
          (fn (name, s) =>
             Harness.checkString ("not UTF-8, unchanged: " ^ name) (toHex s, toHex (B.nfkd s)))
          malformed

      val () = Harness.section "mnemonicToSeed applies NFKD"
      val expected =
        "5c0ada4d7e4f2c6ebca716b4a392b82c60c5fc1274659c82fc9232bd20f7f93d235e7e9ff83e72c2ba13e79ab6afbe381a67744a460ef99d1a1fd8621ffaabc6"
      val () = Harness.checkString "precomposed passphrase"
                 (expected, seed (abandon, "p\195\164ssword"))
      val () = Harness.checkString "decomposed passphrase"
                 (expected, seed (abandon, "pa\204\136ssword"))
      val () = Harness.checkString "full-width mnemonic with ideographic spaces"
                 (seed (abandon, ""),
                  seed ("abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128abandon\227\128\128\239\189\129bout", ""))
      val () = Harness.checkString "passphrase that is not UTF-8 is used as it is"
                 ("2322849847594d60a5948e4bfece3c8702d9e8fa08fe926f208abcaa80953f7e3d547cd43cf7d3191e8fc118ed62e71e7e916a25b2e4b268e0714d8c8bc69a65",
                  seed (abandon, "p\228ssword"))

      (* First entry of the official Japanese vectors (bip32JP, test_JP_BIP39.json):
         eleven times the first word, then the word for index 3, joined by U+3000. *)
      val first = "\227\129\130\227\129\132\227\129\147\227\129\143\227\129\151\227\130\147"
      val last = "\227\129\130\227\129\138\227\129\158\227\130\137"
      val ideographicSpace = "\227\128\128"
      val () = Harness.checkString "official Japanese vector"
                 ("a262d6fb6122ecf45be09c50492b31f92e9beb7d9a845987a02cefda57a15f9c467a17872029a9e92299b5cbdf306e3a0ee620245cbd508959b6cb7ca637bd55",
                  seed (String.concatWith ideographicSpace
                          (List.tabulate (11, fn _ => first) @ [last]),
                        "\227\141\141\227\130\172\227\131\144\227\131\180\227\130\161\227\129\177\227\129\176\227\129\144\227\130\158\227\129\161\227\129\162\229\141\129\228\186\186\229\141\129\232\137\178"))
    in
      ()
    end
end
