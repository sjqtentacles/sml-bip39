# sml-bip39

[![CI](https://github.com/sjqtentacles/sml-bip39/actions/workflows/ci.yml/badge.svg)](https://github.com/sjqtentacles/sml-bip39/actions/workflows/ci.yml)

[BIP-39](https://github.com/bitcoin/bips/blob/master/bip-0039.mediawiki)
mnemonic seed phrases in pure Standard ML — entropy ⇄ mnemonic (English
2048-word list, SHA-256 checksum) and seed derivation via
PBKDF2-HMAC-SHA512, supplied by the vendored
[`sml-crypto`](https://github.com/sjqtentacles/sml-crypto) and
[`sml-codec`](https://github.com/sjqtentacles/sml-codec). No FFI, no external
dependencies, and **deterministic**, byte-identically under both
[MLton](http://mlton.org/) and [Poly/ML](https://www.polyml.org/).

## Status

- 166 assertions, green on MLton and Poly/ML.
- Basis-library only; deterministic across compilers.
- Vendors `sml-crypto` + `sml-codec` (Layout B), so the repo builds standalone.
- Validated against the **official Trezor BIP-39 English vectors** (all 24:
  entropy → mnemonic → 512-bit seed with the standard `"TREZOR"` passphrase),
  plus the canonical empty-passphrase seed and one official Japanese vector
  (seed derivation only; the wordlist is English).
- English wordlist vendored under [`data/english.txt`](data/english.txt)
  (SHA-256 `2f5eed53a4727b4bf8880d8f3f199efc90e58503646d9ff8eff3a2ed3b24dbda`).

## Install

With [`smlpkg`](https://github.com/diku-dk/smlpkg):

```
smlpkg add github.com/sjqtentacles/sml-bip39
smlpkg sync
```

Include the MLB from your own (it pulls in the vendored `sml-crypto` +
`sml-codec`):

```
local
  $(SML_LIB)/basis/basis.mlb
  lib/github.com/sjqtentacles/sml-bip39/... (via smlpkg)
in
  ...
end
```

This brings `structure Bip39` (and the vendored codec/crypto structures) into
scope.

## Quick start

```sml
(* entropy and seed are raw byte strings: one byte per char, 0-255 *)

(* 16-byte (128-bit) entropy -> 12-word mnemonic *)
val mnemonic = Bip39.entropyHexToMnemonic "0c1e24e5917779d297e14d45f14e1a1a"
(* "army van defense carry jealous true garbage claim echo media make crunch" *)

val ok   = Bip39.isValid mnemonic                          (* true *)
val ent  = Bip39.mnemonicToEntropyHex mnemonic             (* SOME "0c1e24..." *)

(* seed = PBKDF2-HMAC-SHA512(mnemonic, "mnemonic"^passphrase, 2048, 64 bytes) *)
val seed = Bip39.mnemonicToSeed {mnemonic = mnemonic, passphrase = ""}
val hex  = Bip39.mnemonicToSeedHex {mnemonic = mnemonic, passphrase = "TREZOR"}
```

## Demo

`make example` runs [`examples/demo.sml`](examples/demo.sml):

```
sml-bip39 demo
==============
entropy (hex)   : 0c1e24e5917779d297e14d45f14e1a1a
mnemonic        : army van defense carry jealous true garbage claim echo media make crunch
round-trips     : true
isValid         : true
seed (no pass)  : 5b56c417303faa3fcba7e57400e120a0ca83ec5a4fc9ffba757fbe63fbd77a89a1a3be4c67196f57c39a88b76373733891bfaba16ed27a813ceed498804c0570

Official Trezor vector (entropy 00000000000000000000000000000000):
  mnemonic      : abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about
  seed (TREZOR) : c55257c360c07c72029aebc1b53c05ed0362ada38ead3e3e9efa3708e53495531f09a6987599d18264c1e1c92f2cf141630c7a3c4ab7c81b2f001698e7463b04
```

## What's inside

| Function | Behavior |
| --- | --- |
| `entropyToMnemonic : string -> string` | raw entropy bytes → mnemonic; raises `InvalidEntropy` unless the length is 16/20/24/28/32 bytes |
| `mnemonicToEntropy : string -> string option` | mnemonic → raw entropy bytes; `NONE` on bad word count, unknown word, or failed checksum |
| `normalize : string -> string` | words re-joined with single spaces; space, tab, LF and CR separate |
| `nfkd : string -> string` | Unicode normalization form KD of UTF-8 text; a string that is not valid UTF-8 is returned unchanged |
| `mnemonicToSeed : {mnemonic, passphrase} -> string` | 64-byte BIP-39 seed (PBKDF2-HMAC-SHA512, 2048 iterations) |
| `isValid : string -> bool` | `true` iff `mnemonicToEntropy` succeeds |
| `entropyHexToMnemonic : string -> string` | hex entropy → mnemonic; raises `InvalidHex` on non-hex input |
| `mnemonicToEntropyHex : string -> string option` | mnemonic → hex entropy |
| `mnemonicToSeedHex : {mnemonic, passphrase} -> string` | seed as 128-char lowercase hex |

### Conventions

- **Bytes as `string`.** Entropy and the derived seed are raw byte strings (one
  char per byte, 0–255), matching the rest of the sjqtentacles crypto/codec
  family. `*Hex` helpers convert to/from hexadecimal.
- **Checksum.** `entropyToMnemonic` appends `ENT/32` checksum bits taken from
  the leading bits of `SHA-256(entropy)`; `mnemonicToEntropy` verifies them.
- **Seed derivation.** `seed = PBKDF2(PRF = HMAC-SHA512, password = mnemonic,
  salt = "mnemonic" ^ passphrase, c = 2048, dkLen = 64)`. `mnemonicToSeed` does
  **not** validate the checksum — seed derivation is defined for any string;
  call `isValid` first if you need that guarantee.
- **Normalization.** `mnemonicToSeed` puts the mnemonic and the passphrase into
  Unicode normalization form KD (`nfkd`), as BIP-39 requires, so `"pässword"`
  gives the same seed whether `ä` is typed as one character or as `a` plus a
  combining mark. It then joins the words of the mnemonic with single spaces
  (`normalize`), so a trailing newline or a doubled space does not change the
  seed. ASCII passphrases are used as they are. The tables are Unicode 16.0.0,
  generated by [`tools/gen_nfkd.py`](tools/gen_nfkd.py); characters added to
  Unicode later are left as they are, and so is a string that is not valid UTF-8.

### Warning: seeds that changed

`mnemonicToSeed` and `mnemonicToSeedHex` used to hash the mnemonic and the
passphrase exactly as given. They now return a **different seed, and so a
different wallet**, for

- a mnemonic with extra white space: a trailing newline, leading or doubled
  spaces, tabs;
- a mnemonic or passphrase with non-ASCII characters that NFKD changes, such as
  a precomposed `ä`, a full-width letter or a Hangul syllable.

An ASCII passphrase, with a mnemonic in ASCII written with single spaces and
nothing around it, is not affected. In general the seed is the same as before if
`Bip39.normalize (Bip39.nfkd m) = m` and `Bip39.nfkd p = p`.

If funds sit in a wallet derived from an affected string, compute the old seed
by hashing those exact strings:

```sml
val oldSeed = Pbkdf2.pbkdf2Sha512   (* in scope with structure Bip39 *)
  {password = mnemonic, salt = "mnemonic" ^ passphrase, iters = 2048, dkLen = 64}
```

## Build & test

```
make test        # MLton
make test-poly   # Poly/ML
make all-tests   # both
make example     # build + run examples/demo.sml
make clean
```

## License

MIT — see [LICENSE](LICENSE).
