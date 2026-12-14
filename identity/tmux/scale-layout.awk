# tmux layout cells are WIDTHxHEIGHT,X,Y with children in {} or []
function fail(message) {
  print "workspace: " message > "/dev/stderr"
  exit 1
}

function parse_cell(    id, size, delimiter, close_char, child, horizontal) {
  if (!match(input, /^[0-9]+x[0-9]+,[0-9]+,[0-9]+/))
    fail("invalid layout cell")
  split(substr(input, 1, RLENGTH), size, /[x,]/)
  input = substr(input, RLENGTH + 1)
  id = ++nodes
  width[id] = size[1] + 0
  height[id] = size[2] + 0
  if (!width[id] || !height[id])
    fail("empty layout cell")

  delimiter = substr(input, 1, 1)
  if (delimiter != "{" && delimiter != "[") {
    min_w[id] = min_h[id] = 1
    return id
  }

  kind[id] = delimiter
  horizontal = delimiter == "{"
  close_char = horizontal ? "}" : "]"
  do {
    input = substr(input, 2)
    child = parse_cell()
    children[id, ++count[id]] = child
    if (horizontal) {
      min_w[id] += min_w[child] + (count[id] > 1)
      if (min_h[child] > min_h[id]) min_h[id] = min_h[child]
    } else {
      min_h[id] += min_h[child] + (count[id] > 1)
      if (min_w[child] > min_w[id]) min_w[id] = min_w[child]
    }
  } while (substr(input, 1, 1) == ",")
  if (substr(input, 1, 1) != close_char) fail("invalid layout split")
  input = substr(input, 2)
  return id
}

function render(id, w, h, x, y,    horizontal, space, weight, reserve, i, child, old, minimum, part) {
  printf "%dx%d,%d,%d", w, h, x, y
  if (!count[id]) return

  horizontal = kind[id] == "{"
  space = (horizontal ? w : h) - count[id] + 1
  weight = (horizontal ? width[id] : height[id]) - count[id] + 1
  reserve = (horizontal ? min_w[id] : min_h[id]) - count[id] + 1
  printf "%s", kind[id]
  for (i = 1; i <= count[id]; i++) {
    child = children[id, i]
    old = horizontal ? width[child] : height[child]
    minimum = horizontal ? min_w[child] : min_h[child]
    reserve -= minimum
    if (weight < old) fail("invalid layout dimensions")
    part = int(space * old / weight + 0.5)
    if (part < minimum) part = minimum
    if (part > space - reserve) part = space - reserve
    if (i > 1) printf ","
    render(child, horizontal ? part : w, horizontal ? h : part, x, y)
    if (horizontal) x += part + 1
    else y += part + 1
    space -= part
    weight -= old
  }
  if (space || weight) fail("invalid layout dimensions")
  printf "%s", horizontal ? "}" : "]"
}

{
  input = $0
  root = parse_cell()
  if (length(input)) fail("invalid layout geometry")
  if (cols < min_w[root] || rows < min_h[root]) fail("window too small for this layout")
  render(root, cols, rows, 0, 0)
  print ""
}
