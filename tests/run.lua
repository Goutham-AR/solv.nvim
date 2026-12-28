-- Run from the plugin folder: nvim --clean --cmd "set rtp^=." -l tests/run.lua
vim.cmd("filetype plugin indent on | syntax on")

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
  { [[def a = "\"; def b = 1;]], "def b", "solvKeyword" }, -- no escapes in Solv
  { "\"one\ntwo\"; nil", "two", "solvString" },
  { "\"one\ntwo\"; nil", "nil", "solvNil" },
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

vim.fn.delete(dir, "rf")
print(failures == 0 and "all passed" or failures .. " failed")
os.exit(failures == 0 and 0 or 1)
