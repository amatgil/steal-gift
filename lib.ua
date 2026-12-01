#!/usr/bin/env uiua

┌─╴AoCGet
  # The literal quote character, typing it literally makes my lsp freak out
  Quote ↚ @\u{22}

  # key value ? s
  # Takes a single string of the form `Key="Value"` and splits into a key
  # and value (with included error checking)
  ParseKeyValueStr ↚ |1.2 (
    Trim ← ▽⊸(↧⊃(⍜⇌\↥|\↥)≠@\s) ⍣(⌝˜⊂"\r")∘

    ⍣(°□₂|˜⍤0$"Invalid/missing key/value in .env file line: -> _ <-"⊢) ⊸⊜□⊸≠@=
    ∩(⍣°$"\"_\""∘ Trim°□)
  )

  # Read `.env` file and return the corresponding map
  # Map ?
  GetEnvMap ↚ memo(
    ⍣(&fras ".env"|&fras "../.env"|⍤".env (or ../.env) file does not exist"0)
    map ⊜(∩□ParseKeyValueStr)⊸≠@\n
  )

  # Read session cookie from `.env`
  # Expects the file to exist
  # Cookie ?
  ReadCookie ↚ |0 (
    ⍣(°□get"session"|⍤".env file does not contain required `session`"⋅0) GetEnvMap
    ⍤"Session cookie cannot be empty string" ⊸(±⧻)
  )

  # ? keyname
  ReadValue ↚ |1 (
    ⍣(°□get|⍤".env file does not contain required `_`"⋅0) ⊙GetEnvMap
  )

  ReadContactInfo ↚ |0  ⍤"Contact information cannot be empty string" ⊸(±⧻) ReadValue"contact"

  # Read the `$contact` information from `.env`
  # Aoc guidelines ask that, if one is using an automated method to obtain
  # input, that the User-Agent contain a way to contact the user (otherwise,
  # they'll get immediately IP-Banned)
  #
  # Errors if it doesn't exist
  # ReadContactInfo ↚ |0 (
  #  ⍣(°□get"contact"|⍤".env file does not contain required `contact`"⋅0) GetEnvMap
  #  ⍤"Contact information cannot be empty string" ⊸(±⧻)
  # )

  # Path ? Year Day
  # Reads from .env to find full path
  ReadDestPath ↚ |2 (
    GetEnvMap
    ⍣(°□get"cachedInputsPath"|⍤".env file does not contain required `cachedInputsPath`"⋅0)
    $"_/_-_.txt" ⊓(⍣⍜⇌(⌝⊂@/)∘|∘|(⬚@0↙₋₂ °⋕))
  )

  # url ? Year Day Cookie UserAgent
  CreateUrl ↚ |4 $"GET /_/day/_/input HTTP/1.1\r\nHost: adventofcode.com\r\nConnection: close\r\nCookie: session=_\r\nUser-Agent: _\r\n\r\n"

  # ? Filepath Contents
  # Write contents to file, creating its parent directories if they doesn't exist
  MkdirAndWrite ↚ |2.0 &fwa &fmd ⊸(▽⊸(⍜⇌\↥=@/))

  IsDebugOn        ↚ |0 ⍣(1◌get"debug"|0)GetEnvMap  # Is debug on <=> DEBUG="literally anything"
  IsBefore         ↚ |2 ≍⇡2 ⍖⊟                      # is ? X Y
  CurrDate         ↚ |0 ⊏0_2datetime (-×5 3600) now # Date ?
  HasDateArrived   ↚ |2 IsBefore CurrDate⊟          # has ? Year Day
  IsDateAfterEpoch ↚ |2 ¬IsBefore [2015 0] ⊟        # is ? Year Day

  AssertHasArrived  ↚ |2.0 ⍤$"The year/day \"_/_\" still hasn't arrived!" ◡HasDateArrived                      # ? Year Day
  AssertAfterEpoch  ↚ |2.0 ⍤$"The year/day \"_/_\" means before the very first aoc problem!" ◡IsDateAfterEpoch # ? Year Day
  AssertDateIsValid ↚ |2.0 ⊃(AssertHasArrived|AssertAfterEpoch)                                                # ? Year Day

  # CleanedRespones ? HttpResponse
  # Checks that the response is 200 and drops that part of the response
  CleanInput ← |1 (
    ErrStr ← $"Returned:\n\t- Code: _\n\t- Body: _" ⊃(°□⊢|⊡₋₂)⊜□⊸(¬⦷"\r\n")
    "HTTP/1.1 200"
    ⍣⌝⊂(˜⍤0 $"Server did not return 200, are the session cookie and Year/Day correct?\n_" ErrStr ◌)
  )

  # Input ? Year Day
  FetchInput ← (
    CreateUrl ⊙⊙⊃(ReadCookie|ReadContactInfo) # Url ? Year Day
    ⍜&tlsc˜(&rs∞ ⊸&w) "adventofcode.com:443"  # Input ? Url
  )

  # ? ValueName x
  # Errors if x is not a positive integer greater than 0.
  AssertPositiveInteger ← |2.0 (
    ⤙$"Given _ ('_') is not a positive integer"
    ⊃(˜⍤ ×⊃(≥₁|≍⊸⌊)|˜⍤ ≍0type)
  )

  # Input ? Year Day
  # Expects a file called `.env` to exist in the directory containing the session
  # cookie. If Filename does not exist, it will be downloaded; otherwise it is simply read
  # Track caller!
  Call ← |2 (
    ◡(|2.0 ⊓(AssertPositiveInteger"Year"|AssertPositiveInteger"Day"))
    ⍣(⍥(&p"Found local input, reading from disk")IsDebugOn &fras ReadDestPath
    | ( ⍥(&p"No local input found, fetching from server")IsDebugOn
        ◡(|2.0 AssertDateIsValid)
        ◡(|2 FetchInput)                  # Input Year Day ? Year Day
        (|1 CleanInput)                   # Errors if not 200
        (|1 ↘¯1▽⍜⇌\↧ ¬⊸⦷"\r\n\r\n")       # Drop http fluff
        (|3 ⟜˜MkdirAndWrite⊙ReadDestPath) # Input ? Input Year Day
      ))
  )
  # This function was stressing me out (because it's time sensitive) so
  # i'm writing explicit tests for it
  ┌─╴test
    ⍤⤙≍1 IsBefore[2025 0 0] [2024 0 0]
    ⍤⤙≍1 IsBefore[2025 12 1] [2024 11 30]
    ⍤⤙≍0 IsBefore[2024 11 30] [2025 12 1]
    ⍤⤙≍0 IsBefore[2025 12 1] [2025 12 2]
    ⍤⤙≍1 IsBefore[2025 12 2] [2025 12 1]
    ⍤⤙≍0 IsBefore[2025 11 1] [2025 11 2]
    ⍤⤙≍1 IsBefore[2025 11 2] [2025 11 1]
    ⍤⤙≍0 IsBefore[2024 12 5] [2025 12 5]
    ⍤⤙≍1 IsBefore[2025 12 5] [2024 12 5]

    ⍤⤙≍∩□₂"a""b" ParseKeyValueStr $ a=b
    ⍤⤙≍∩□₂"a""b" ParseKeyValueStr $ a="b"
    ⍤⤙≍∩□₂"a""b" ParseKeyValueStr $ a=b
    ⍤⤙≍∩□₂"a""    b" ParseKeyValueStr $ a="    b"
    ⍤⤙≍∩□₂"a""verylong and spaces" ParseKeyValueStr $ a= verylong and spaces
    ⍤⤙≍∩□₂"a"" verylong and spaces " ParseKeyValueStr $ a=" verylong and spaces "
    ⍤⤙≍∩□₂"a""    b  " ParseKeyValueStr $ a="    b  "

    ⍤⤙≍1 IsDateAfterEpoch [2015]
  └─╴
└─╴
