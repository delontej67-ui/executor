Drop .dylib files here.

- Put CydiaSubstrate.dylib (or ElleKit/libhooker) here if your tweak links substrate.
- Everything else gets renamed to RobloxSupport.dylib and injected.
- Frameworks are copied into Roblox.app/Frameworks and rpaths are rewritten to
  @executable_path/Frameworks automatically.
