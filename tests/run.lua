-- Run from the plugin folder: nvim --clean --cmd "set rtp^=." -l tests/run.lua
vim.cmd("filetype plugin indent on | syntax on")
require("solv").setup({ lsp = false }) -- until the tests of the language server

local failures = 0
local function check(name, got, want)
  if vim.deep_equal(got, want) then return end
  failures = failures + 1
  print(("FAIL %s\n  got:  %s\n  want: %s"):format(name, vim.inspect(got), vim.inspect(want)))
end

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
local function open(name, text)
  local path = dir .. "/" .. name
  vim.fn.writefile(vim.split(text, "\n"), path)
  vim.cmd.edit(vim.fn.fnameescape(path))
  return path
end

-- Filetype and options
open("options.slv", "print(1);")
check("filetype", vim.bo.filetype, "solv")
check("commentstring", vim.bo.commentstring, "// %s")
vim.cmd.normal("gcc")
check("comment toggling", vim.api.nvim_get_current_line(), "// print(1);")
vim.cmd("silent write")

-- Highlighting: the group of the first place `text` appears in the line
local count = 0
local function group(line, text)
  count = count + 1
  open("highlight" .. count .. ".slv", line) -- a new buffer, because synID() keeps state between calls
  local row, col = unpack(vim.fn.searchpos([[\V]] .. vim.fn.escape(text, [[\]]), "cnw"))
  return vim.fn.synIDattr(vim.fn.synID(row, col, 1), "name")
end
for _, case in ipairs({
  { "def x = 1;", "def", "solvKeyword" },
  { "def f(n) needs n > 0 = n;", "needs", "solvKeyword" },
  { "def f(n) needs n > 0 = n;", "f(", "solvFunction" },
  { "if a { b } else { c }", "else", "solvConditional" },
  { "match a { _ => 1 }", "match", "solvConditional" },
  { "match a { _ => 1 }", "_", "solvWildcard" },
  { "match a { _ => 1 }", "=>", "solvOperator" },
  { "while a or b { }", "while", "solvRepeat" },
  { "while a or b { }", "or", "solvOperator" },
  { "matcher = 1;", "matcher", "" },
  { "a_ = needle;", "needle", "" },
  { "80..90 => 1", "80", "solvNumber" },
  { "80..90 => 1", "..", "solvOperator" },
  { "80..90 => 1", "90", "solvNumber" },
  { "1.5..=2.5 => 1", ".5", "solvNumber" },
  { "1.5..=2.5 => 1", "..=", "solvOperator" },
  { "a1 = b;", "1", "" },
  { "true", "true", "solvBoolean" },
  { "nil", "nil", "solvNil" },
  { "print(x);", "print", "solvBuiltin" },
  { "push(xs, len(xs));", "push", "solvBuiltin" },
  { "push(xs, len(xs));", "len", "solvBuiltin" },
  { "has(m, 1);", "has", "solvBuiltin" },
  { "for x in xs { }", "in", "solvRepeat" },
  { "for x in (xs) { }", "in", "solvRepeat" },
  { "inner = 1;", "in", "" },
  { "a[0] = 1;", "[", "" },
  { "a[0] = 1;", "0", "solvNumber" },
  { [[({"a": 1})]], ":", "" },
  { "f(x);", "f", "solvCall" },
  { "struct Dog { name, age = 0 }", "struct", "solvKeyword" },
  { "struct Dog { name, age = 0 }", "Dog", "solvStruct" },
  { "struct Dog { name, age = 0 }", "name", "" },
  { "structs = 1;", "structs", "" },
  { "def Dog.speak(self) = 1;", "Dog", "solvStruct" },
  { "def Dog.speak(self) = 1;", "speak", "solvFunction" },
  { "def Stack.push(self, x) = 1;", "push", "solvFunction" },
  { "stack.push(1);", "push", "solvCall" },
  { "stack.push;", "push", "" },
  { "1..len(x) => 1", "len", "solvBuiltin" },
  { "rex.age = 3;", "age", "" },
  { "class = 1;", "class", "" },
  { "this = 1;", "this", "" },
  { "parent = 1;", "parent", "" },
  { "a / b // c", "/", "solvOperator" },
  { "a / b // c", "// c", "solvComment" },
  { [["// no"]], "// no", "solvString" },
  { [[def a = "\"; def b = 1;"; nil]], "def b", "solvString" }, -- \" doesn't end it
  { [[def a = "\"; def b = 1;"; nil]], "nil", "solvNil" },
  { [["a\\"; nil]], "nil", "solvNil" },
  { [["one\ntwo"]], [[\n]], "solvEscape" },
  { [["a\tb\rc"]], [[\r]], "solvEscape" },
  { [["a\\b"]], [[\\]], "solvEscape" },
  { [["say \"hi\""]], [[\"hi]], "solvEscape" },
  { [["smile \u{1F600}"]], [[\u{1F600}]], "solvEscape" },
  { [["\u{1F600}x"]], "x", "solvString" },
  { [["bad \q"]], [[\q]], "solvEscapeError" },
  { "1e21", "1e21", "solvNumber" },
  { "x = 2.5e-7;", "e-7", "solvNumber" },
  { "x = 3E+2;", "E+2", "solvNumber" },
  { "x = 1e;", "e", "" },
  { "x = 7 % 3;", "%", "solvOperator" },
  { "\"one\ntwo\"; nil", "two", "solvString" },
  { "\"one\ntwo\"; nil", "nil", "solvNil" },
  -- Every keyword
  { "enum Shape { Empty }", "enum", "solvKeyword" },
  { "enum Shape { Empty }", "Shape", "solvStruct" },
  { "while true { break; }", "break", "solvKeyword" },
  { "while true { continue; }", "continue", "solvKeyword" },
  { "return 1;", "return", "solvKeyword" },
  { "use shapes;", "use", "solvInclude" },
  { "pub def f() = 1;", "pub", "solvInclude" },
  { "use games.board as b;", "as", "solvInclude" },
  { "def Dog.speak(self) = self.name;", "self.", "solvSelf" },
  { "myself = 1;", "myself", "" },
  -- Types
  { "def price: number = 2.5;", "number", "solvBuiltinType" },
  { "def ok: bool = true;", "bool", "solvBuiltinType" },
  { "def describe(x: any) = 1;", "any", "solvBuiltinType" },
  { "def names: [string] = [];", "string", "solvBuiltinType" },
  { "def nickname: string? = nil;", "?", "solvOperator" },
  { "def area(s: Shape) -> Size { }", "Shape", "solvType" },
  { "def area(s: Shape) -> Size { }", "->", "solvOperator" },
  { "def area(s: Shape) -> Size { }", "Size", "solvType" },
  { "def c: shapes.Circle = x;", "Circle", "solvType" },
  { "def c: shapes.Circle = x;", "shapes", "" },
  { "def l: [Dog] = [];", "Dog", "solvType" },
  { "def m: {string: Dog} = {};", "Dog", "solvType" },
  { "def s: Stack<Dog> = x;", "Stack", "solvType" },
  { "def s: Stack<Dog> = x;", "Dog", "solvType" },
  { "def f: def(Dog) -> Cat = g;", "Cat", "solvType" },
  { "n: number => 1,", "number", "solvBuiltinType" },
  { "d: Dog => d.name,", "Dog", "solvType" },
  { [[def ages = {"Bo": count};]], "count", "" },
  { "Dog { name: rex }", "rex", "" },
  { "Dog { name: rex }", "Dog", "" },
}) do
  check("highlight " .. case[2] .. " in " .. case[1], group(case[1], case[2]), case[3])
end

-- Indentation: `gg=G` on flattened code gives the original back
local code = [[
def withdraw(balance, amount)
  needs amount > 0 and amount <= balance {
  // a brace in a comment {
  def text = "a brace in a string {";
  balance - amount
}

def grade(score) = match score {
  90.. => "A",
  1 | 2 => {
    print("low");
    "B"
  }
  _ => if score == 0 {
    "none"
  } else {
    "F"
  },
};

def total =
  1 +
  2;

for def i = 0; i < 3; i = i + 1
{
  print(
    f(i, 1)
  );
}

if a and
  b {
  print("done");
}

def people = [
  {"name": "Asha", "langs": ["solv", "c"]},
  {
    "name": "Ravi",
    "langs": [
      "lua",
    ],
  },
];
def ages = {
  "Asha": 30,
  "Ravi":
    28,
};
for name in ages {
  print(ages[
    name
  ]);
}
struct Dog {
  name,
  tricks = [
    "sit",
  ],
}
def rex = Dog {
  name:
    "Rex",
};
rex
  .learn("roll")
  .each(def(trick) {
    print(trick);
  });
print("end");]]
open("indent.slv", (code:gsub("\n +", "\n")))
vim.cmd("silent normal! gg=G")
check("indent", vim.api.nvim_buf_get_lines(0, 0, -1, false), vim.split(code, "\n"))
local text = 'def f() {\ndef a = "one\n     two";\n}'
open("string.slv", text)
vim.cmd("silent normal! gg=G")
check("indent leaves strings alone", vim.api.nvim_buf_get_lines(0, 2, 3, false), { '     two";' })

-- Typing
open("typing.slv", "")
vim.cmd("silent write")
vim.cmd(vim.api.nvim_replace_termcodes("normal! idef f()<CR>needs true {<CR>1<CR>}<CR>f();", true, true, true))
check("typing", vim.api.nvim_buf_get_lines(0, 0, -1, false), { "def f()", "  needs true {", "  1", "}", "f();" })
open("typing_list.slv", "")
vim.cmd("silent write")
vim.cmd(vim.api.nvim_replace_termcodes("normal! idef l = [<CR>1,<CR>];<CR>l;", true, true, true))
check("typing a list", vim.api.nvim_buf_get_lines(0, 0, -1, false), { "def l = [", "  1,", "];", "l;" })

-- Running, with a stand-in for solv that shows what it was given
local fake = dir .. "/fake solv"
vim.fn.writefile({ "#!/bin/sh", 'echo "ran $1"', 'cat "$1"' }, fake)
vim.fn.setfperm(fake, "rwxr-xr-x")
require("solv").setup({ path = fake })
local path = open("my file.slv", "old")
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "new" })
local source = vim.api.nvim_get_current_win()
local function output()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" then
      return (table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), ""):gsub("%s+$", ""))
    end
  end
  return ""
end
local function wait_for(pattern)
  return vim.wait(5000, function() return output():find(pattern) ~= nil end)
end
vim.cmd.SolvRun()
check("run saves and runs the file", wait_for("my file%.slvnew"), true)
check("run keeps the cursor in the source", vim.api.nvim_get_current_win(), source)
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "again" })
vim.cmd.SolvRun()
check("run again", wait_for("my file%.slvagain"), true)
check("run reuses its window", #vim.api.nvim_list_wins(), 2)

local message
vim.notify = function(text) message = text end
require("solv").setup({ path = "/no/such/solv" })
vim.cmd.SolvRun()
check("missing solv", message and message:find("/no/such/solv", 1, true) ~= nil, true)

-- The language server, with the solv binary in $SOLV, or beside this plugin
local solv = vim.env.SOLV or vim.fs.normalize(vim.fn.getcwd() .. "/../solv/bin/solv")
if vim.fn.executable(solv) == 0 then
  failures = failures + 1
  print("FAIL language server: no solv at " .. solv .. "; set $SOLV")
else
  vim.cmd("silent! %bwipeout!")
  vim.notify = function(text) message = text end
  require("solv").setup({ path = solv, lsp = true })
  local project = dir .. "/project"
  vim.fn.mkdir(project .. "/.git", "p")
  project = vim.uv.fs_realpath(project)
  vim.fn.writefile({
    "// A circle",
    "pub struct Circle { radius: number }",
    "pub def grow(c: Circle, by: number) -> Circle = Circle { radius: c.radius + by };",
  }, project .. "/shapes.slv")
  vim.fn.writefile({
    "use shapes;",
    "use std.strings;",
    "def big = shapes.grow(shapes.Circle { radius: 1 }, 2);",
    "def words = strings.split(\"a b\", \" \");",
    "print(big.radius);",
  }, project .. "/main.slv")
  vim.cmd.edit(vim.fn.fnameescape(project .. "/main.slv"))
  local buf = vim.api.nvim_get_current_buf()
  local function client()
    return vim.lsp.get_clients({ bufnr = buf, name = "solv" })[1]
  end
  check("lsp attaches", vim.wait(5000, function() return client() ~= nil end), true)
  check("lsp root", client() and client().root_dir, project)

  local function request(method, row, col)
    local params = vim.lsp.util.make_position_params(0, "utf-16")
    params.position = { line = row, character = col }
    local answers = vim.lsp.buf_request_sync(buf, method, params, 5000) or {}
    for _, answer in pairs(answers) do
      if answer.result then return answer.result end
    end
  end
  local hover = request("textDocument/hover", 2, 19) -- grow
  check("lsp hover", hover and hover.contents.value,
    "```solv\ngrow: def(shapes.Circle, number) -> shapes.Circle\n```")
  local definition = request("textDocument/definition", 2, 19)
  definition = definition and (definition[1] or definition)
  check("lsp definition", definition and vim.uv.fs_realpath(vim.uri_to_fname(definition.uri)), project .. "/shapes.slv")
  check("lsp definition line", definition and definition.range.start.line, 2)
  local std = request("textDocument/definition", 3, 22) -- split
  std = std and (std[1] or std)
  check("lsp definition in std", std and vim.uri_to_fname(std.uri):match("/std/strings%.slv$") ~= nil, true)

  vim.api.nvim_buf_set_lines(buf, 4, 5, false, { "print(big.rad" })
  local completion = request("textDocument/completion", 4, 13)
  local labels = {}
  for _, item in ipairs(completion and (completion.items or completion) or {}) do
    labels[#labels + 1] = item.label
  end
  check("lsp completion", labels, { "radius" })

  vim.api.nvim_buf_set_lines(buf, 4, 5, false, { "print(big.size);" })
  local function errors() return vim.diagnostic.get(buf, { severity = vim.diagnostic.severity.ERROR }) end
  local function size_error()
    for _, error in ipairs(errors()) do
      if error.message:find("size", 1, true) then return error end
    end
  end
  check("lsp errors", vim.wait(5000, function() return #errors() == 1 and size_error() ~= nil end), true)
  check("lsp error line", size_error() and size_error().lnum, 4)
  vim.api.nvim_buf_set_lines(buf, 4, 5, false, { "print(big.radius);" })
  check("lsp errors go away", vim.wait(5000, function() return #errors() == 0 end), true)
  for _, c in ipairs(vim.lsp.get_clients()) do c:stop() end
  vim.wait(2000, function() return #vim.lsp.get_clients() == 0 end)

  -- Before 0.11, with vim.lsp.start()
  package.loaded["solv"] = nil
  local config, enable = vim.lsp.config, vim.lsp.enable
  vim.lsp.enable("solv", false)
  vim.lsp.config, vim.lsp.enable = nil, nil
  require("solv").setup({ path = solv })
  vim.cmd("silent! %bwipeout!")
  vim.cmd.edit(vim.fn.fnameescape(project .. "/shapes.slv"))
  buf = vim.api.nvim_get_current_buf()
  check("lsp attaches before 0.11", vim.wait(5000, function() return client() ~= nil end), true)
  check("lsp root before 0.11", client() and client().root_dir, project)
  for _, c in ipairs(vim.lsp.get_clients()) do c:stop() end
  vim.wait(2000, function() return #vim.lsp.get_clients() == 0 end)
  vim.lsp.config, vim.lsp.enable = config, enable

  -- No solv: one message, which says where it looked
  package.loaded["solv"] = nil
  message = nil
  require("solv").setup({ path = "/no/such/solv" })
  vim.cmd.edit(vim.fn.fnameescape(project .. "/main.slv"))
  check("lsp without solv", message and message:find("language server", 1, true) ~= nil
    and message:find("/no/such/solv", 1, true) ~= nil, true)
  message = nil
  vim.cmd.edit(vim.fn.fnameescape(project .. "/shapes.slv"))
  check("lsp without solv says it once", message, nil)
end

vim.fn.delete(dir, "rf")
print(failures == 0 and "all passed" or failures .. " failed")
os.exit(failures == 0 and 0 or 1)
