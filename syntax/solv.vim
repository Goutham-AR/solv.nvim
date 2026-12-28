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
syn match solvStruct   "\%(\<struct\s\+\)\@<=\h\w*"
syn match solvStruct   "\%(\<def\s\+\)\@<=\h\w*\ze\s*\."
syn match solvWildcard "\<_\ze\s*\%(=>\|if\>\)"

syn keyword solvKeyword     def return needs struct
syn keyword solvConditional if else match
syn keyword solvRepeat      for in while
syn keyword solvOperator    and or
syn keyword solvBoolean     true false
syn keyword solvNil         nil

syn match solvOperator "[-+*/!=<>|]"
syn match solvOperator "=>\|[=!<>]=\|\.\.=\="
syn match solvNumber   "\<\d\+\%(\.\d\+\)\="

" Strings have no escapes and can span lines.
syn region  solvString  start=+"+ end=+"+ contains=@Spell
syn keyword solvTodo    TODO FIXME NOTE XXX contained
syn match   solvComment "//.*" contains=solvTodo,@Spell

syn sync fromstart

hi def link solvCall        Function
hi def link solvBuiltin     Special
hi def link solvFunction    Function
hi def link solvStruct      Type
hi def link solvWildcard    Special
hi def link solvKeyword     Keyword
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
