# How a script reads the prose of a file: the comments and docstrings of a source file, and every
# line of a Markdown document, which is prose throughout. It is loaded by `comments_awk` of
# `comments.sh`, which gives it the lists of extensions by their comment markers, and never run
# alone. The script that loads it calls `begin_file()` at the first line of every file, then
# `prose($0)` for every line. The script drives the reading line by line, since what it does at a
# line depends on state of its own, such as which lines a change touches. `rust-text.awk`, which
# reads a file whole before it is checked, drives its reading itself.
#
# In a Markdown document every line is prose. In a source file only the lines that begin with a
# comment marker are, and the lines of a docstring, since the formatter keeps the code; a comment
# after code is not read. A docstring begins a line with `"""` followed by its text (its summary,
# as ruff checks by `D212`). It stands right after the header of a definition, a comment after it
# allowed, or at the top of its module, and a line with `"""` ends it.

BEGIN {
    # The comment markers a line of a source file begins with, by the style of its language.
    marker["slash"] = "^[ \t]*//[/!]?"
    marker["block"] = "^[ \t]*(//|/[*][*]?|[*])"
    marker["hash"] = "^[ \t]*#+"
    n = split(slash, list, " "); for (i = 1; i <= n; i++) style_of[list[i]] = "slash"
    n = split(block, list, " "); for (i = 1; i <= n; i++) style_of[list[i]] = "block"
    n = split(hash, list, " "); for (i = 1; i <= n; i++) style_of[list[i]] = "hash"
    n = split(quotes, list, " "); for (i = 1; i <= n; i++) quoted[list[i]] = 1
}

# The extension of `file`.
function extension(file) {
    sub(/.*\./, "", file)
    return file
}

# The style of the comments of `file`, or "" for a Markdown document. Every other file of no
# extension known, a script chosen by its first line `#!` or a file of git, has the comments of `#`.
function style(file) {
    if (file ~ /\.md$/) return ""
    if (extension(file) in style_of) return style_of[extension(file)]
    return "hash"
}

# Sets what the reading of a file starts from, at its first line.
function begin_file() {
    comments = style(FILENAME)
    docstrings = extension(FILENAME) in quoted
    in_doc = 0
    code = ""
}

# Where the prose of the line `record` begins. It sets `line`, the line with a carriage return at
# its end stripped and each UTF-8 sequence replaced by one character, so that lengths and positions
# are characters. It sets `mark`, the length of the comment marker before the prose, and `comment`,
# which tells the comments of a file apart. In a Markdown document every line is prose. The marker
# of a block is `*` on every line, so that its lines are one comment. That of a docstring is its
# opening quotes on its first line, and their indentation on every further line, so that its prose
# begins in the same column on all of them. Returns 0 for a line without prose: code, and a line
# that only closes a docstring. Follows `code`, the last line of code before, by which a docstring
# is told apart from another string.
function prose(record) {
    line = record
    sub(/\r$/, "", line)
    gsub(/[\300-\367][\200-\277]*/, "x", line)
    mark = 0
    comment = ""
    if (in_doc) {
        mark = doc_indent
        comment = "\"\"\""
        if (line ~ /"""/) { in_doc = 0; code = "\"\"\"" }
        return line !~ /^[ \t]*"""[ \t]*$/
    }
    if (docstrings && code ~ /(^|:)[ \t]*(#.*)?$/ && match(line, /^[ \t]*[rR]?"""[^ \t),.;#\]}]/)) {
        mark = RLENGTH - 1
        match(line, /^[ \t]*/)
        doc_indent = RLENGTH
        in_doc = substr(line, mark + 1) !~ /"""/
        if (!in_doc) code = "\"\"\""
        comment = "\"\"\""
        return 1
    }
    if (comments == "") return 1
    if (!match(line, marker[comments])) {
        if (line ~ /[^ \t]/) code = line
        return 0
    }
    mark = RLENGTH
    comment = substr(line, 1, mark)
    gsub(/[ \t]/, "", comment)
    sub(/^\/\*\*?$/, "*", comment)
    return 1
}
