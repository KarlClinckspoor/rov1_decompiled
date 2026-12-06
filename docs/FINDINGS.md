# Findings: bugs, quirks and open oddities

Each entry says how it was established: **read** (traced in the code), **probed** (observed in the emulator),
or **unverified** (inferred, not exercised). Bugs are recorded here, never "fixed" in the source
(docs/LESSONS.md).

1. **Link record escape is asymmetric (unverified).** `LinkSendRecordByte` (1:`$46A2`) encodes a record
   byte as xor `$80`, but first maps `$4F`→`$4E`; the decoder `LinkReadRecordByte` (0:`$3B0A`) only xors
   `$80`, so a sent `$4F` arrives as `$4E`. Either records never contain `$4F` (a defensive escape) or this
   is a latent bug. Could not be probed: the emulator cannot negotiate a link (see HANDOFF). B6.
2. **Pitch-bend table overlaps code (unverified).** `ApplyPitchBend` (2:`$460F`) reads bend-sequence
   pointers at 2:`$4400`+2·index, but `$4400` is inside `ExecSoundCommands`' traced code. Either pitch bend
   is never enabled with a valid index in practice, or the table address is wrong. No data label proposed
   there. B3.
3. **`$C3` loops forever (unverified).** Static read of `HandleSoundCmdC`'s loop records says the `$C3`
   variant overwrites the count with 1 each pass, i.e. an infinite loop; `$C2` is the counted loop. Not
   probed. B3.
4. **NR51 panning shadow looks vestigial (unverified).** `UpdateSoundHardware` builds a panning shadow in
   `hSoundPanning` (`$FFE7`) every frame, but rNR51 is only written at reset (`$BB`). B3.
5. **Write to the read-only LY register (read).** The two-player negotiation (3:`$72xx`,
   `.NegotiateSetPositions` path) does `ldh [rLY], a`. Harmless on hardware; kept as-is. B6.
6. **`$FB` state-block asymmetry (open).** The master sends the block from `$C539`, the slave receives into
   `$C71F` (and `EnterArea` swaps them). Likely the paired current/previous object-count bytes; B2/B4 to
   confirm. B6.
7. **`$CE` is overloaded (read, not a bug).** On the master serial path it pauses the serial clock; in the
   slave queue it invokes a bank-2 sound routine via 0:`$0630`. Both meanings are real; keep them distinct.
   B6.
8. **FORMATS/rov-dx "sprite loader at 0:$2945" is mid-instruction (read).** `$2945` is an operand byte of
   `ld [$2100], a` at 0:`$2944`; the loader routine starts earlier (inside 0:`$28E8`'s region). The frame
   selection code FORMATS §4 describes is at 0:`$2947`+. B2 to name the routine and correct the address.
9. **Dead LCD blink loop (read).** 2:`$4000` (`LcdBlinkLoop`) toggles LCDC bit 0 and delays, forever; reached
   only from 0:`$03AB`, which nothing calls. Debug leftover. B3.
