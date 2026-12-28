" Follows src/scanner.c in the solv repository.
if exists("b:current_syntax")
  finish
endif

syn case match

syn match solvCall     "\<\h\w*\ze\s*("
syn match solvBuiltin  "\<\%(print\|push\|len\|has\)\ze\s*("
" Not a builtin after a single dot, as in `stack.push(1)`
syn match solvCall     "\%(\.\@<!\.\s*\)\@<=\h\w*\ze\s*("
syn match solvFunction "\%(\<def\s\+\%(\h\w*\s*\.\s*\)\=\)\@<=\h\w*\ze\s*("
syn match solvStruct   "\%(\<\%(struct\|enum\)\s\+\)\@<=\h\w*"
syn match solvStruct   "\%(\<def\s\+\)\@<=\h\w*\ze\s*\."
syn match solvWildcard "\<_\ze\s*\%(=>\|if\>\)"

syn keyword solvKeyword     def return needs struct enum break continue
syn keyword solvInclude     use pub as
syn keyword solvConditional if else match
syn keyword solvRepeat      for in while
syn keyword solvOperator    and or
syn keyword solvBoolean     true false
syn keyword solvNil         nil
syn keyword solvSelf        self
syn keyword solvBuiltinType number string bool any

syn match solvOperator "[-+*/%!=<>|?]"
syn match solvOperator "=>\|->\|[=!<>]=\|\.\.=\="
syn match solvNumber   "\<\d\+\%(\.\d\+\)\=\%([eE][-+]\=\d\+\)\="

" A name written as a type, like `Shape` or `shapes.Circle`, after : -> [ { or <.
" Other names there can be values, as in `{"a": count}`.
syn match solvType "\%(\%(:\|->\|[[{<]\)\s*\%([[{(<]\s*\)*\%(\h\w*\s*\.\s*\)\=\)\@<=\u\w*"

" Strings can span lines. A backslash that starts no escape is an error.
syn region  solvString      start=+"+ skip=+\\\\\|\\"+ end=+"+ contains=solvEscapeError,solvEscape,@Spell
syn match   solvEscapeError "\\." contained
syn match   solvEscape      "\\[ntr\\"]" contained
syn match   solvEscape      "\\u{\x\{1,6}}" contained
syn keyword solvTodo        TODO FIXME NOTE XXX contained
syn match   solvComment     "//.*" contains=solvTodo,@Spell

syn sync fromstart

hi def link solvCall        Function
hi def link solvBuiltin     Special
hi def link solvFunction    Function
hi def link solvStruct      Type
hi def link solvWildcard    Special
hi def link solvKeyword     Keyword
hi def link solvInclude     Include
hi def link solvSelf        Special
hi def link solvBuiltinType Type
hi def link solvType        Type
hi def link solvEscape      SpecialChar
hi def link solvEscapeError Error
hi def link solvConditional Conditional
hi def link solvRepeat      Repeat
hi def link solvOperator    Operator
hi def link solvBoolean     Boolean
hi def link solvNil         Constant
hi def link solvNumber      Number
hi def link solvString      String
hi def link solvTodo        Todo
hi def link solvComment     Comment

let b:current_syntax = "solv"
