# x86_64 ISO
No copy of the Archiso `releng` profile is stored here. `build/build-iso.sh` copies it from the
installed `archiso` package and patches the copy. MODS-specific files live in
`configs/x86_64/airootfs/`. Output goes to `build/dist/`.
