    BEGIN {
      while ((getline pattern < list) > 0) patterns[++count] = tolower(pattern)
    }
    function listed(text, i) {
      gsub("github[.]com[/:]" ref, " ", text)
      gsub("(^[+-]?|[ \t\"`(\047<=[])" ref, " ", text)
      text = tolower(text)
      for (i = 1; i <= count; i++)
        if (index(text, patterns[i])) return 1
      return 0
    }
    function emit(location) {
      print location
      found = 1
    }
    history && /^\001/ { commit = substr($0, 2); in_diff = 0; next }
    history && /^diff --git / { in_diff = 1 }
    history && !in_diff && /^[Cc]o-authored-by: [^<>]+ <[^<>@]+@users\.noreply\.github\.com>$/ { next }
    history {
      if (!(commit in seen) && listed($0)) { seen[commit] = 1; emit(commit) }
      next
    }
    match($0, /:[0-9]+:/) {
      if (listed(substr($0, RSTART + RLENGTH)))
        emit(substr($0, 1, RSTART + RLENGTH - 2))
    }
    END { exit found ? 1 : 0 }
