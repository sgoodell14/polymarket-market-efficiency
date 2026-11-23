-- Let every adjacent paragraph flow beside the image and then below it.
-- Apply at render time so subsequent Word imports preserve the layout.
local function align_figure(block)
  if not quarto.doc.is_format("html") then return nil end
  if block.classes:includes("method-inline") then
    local figures, paragraphs
    for _, child in ipairs(block.content) do
      if child.t == "Div" and child.classes:includes("method-inline-figures") then figures = child.content end
      if child.t == "Div" and child.classes:includes("method-inline-copy") then paragraphs = child.content end
    end
    if figures and paragraphs and #figures == #paragraphs then
      local result = pandoc.Blocks({})
      for i, figure in ipairs(figures) do
        figure.classes:insert("method-figure-float")
        result:insert(pandoc.Div({figure, paragraphs[i]},
          pandoc.Attr("", {"method-prose", "method-prose-flow"})))
      end
      return result
    end
  end
  if not block.classes:includes("method-prose") then return nil end
  local figure = block.content[1]
  if not figure or figure.t ~= "Div" or not figure.classes:includes("method-figure") then
    return nil
  end
  if not block.classes:includes("method-prose-flow") then block.classes:insert("method-prose-flow") end
  if not figure.classes:includes("method-figure-float") then figure.classes:insert("method-figure-float") end
  return block
end

-- Keep this subsection heading directly above its prose, beside the figure title.
local function attach_topic_heading(blocks)
  if not quarto.doc.is_format("html") then return nil end
  local result = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    local previous = result[#result]
    if block.t == "Div" and block.classes:includes("method-prose-flow")
        and block.content[1].identifier == "figure-20"
        and previous and previous.t == "Para"
        and pandoc.utils.stringify(previous) == "Cluster-Topic Comparison" then
      result:remove(#result)
      block.content:insert(2, pandoc.Div({previous},
        pandoc.Attr("", {"method-prose-heading"})))
    end
    result:insert(block)
  end
  return result
end

-- Attach a source to the preceding figure, including when prose wraps beside it.
-- Keep this at render time so the author's Word text survives fresh imports.
local function attach_figure_sources(blocks)
  if not quarto.doc.is_format("html") then return nil end
  local result = pandoc.Blocks({})
  local figure
  for _, block in ipairs(blocks) do
    if block.t == "Div" and block.classes:includes("method-figure") then
      figure = block
    elseif block.t == "Header" or (block.t == "Div" and block.classes:includes("method-equation")) then
      figure = nil
    end
    local first = block.t == "Para" and block.content[1] or nil
    local is_source = first and first.t == "Str"
      and (first.text:lower() == "citation:" or first.text:lower() == "source:")
    local caption
    if is_source and figure and figure.t == "Div"
        and figure.classes:includes("method-figure") then
      for _, paragraph in ipairs(figure.content) do
        if paragraph.t == "Para" then
          for _, inline in ipairs(paragraph.content) do
            if inline.t == "Span" and inline.classes:includes("method-caption") then
              caption = inline
            end
          end
        end
      end
    end
    if caption then
      local source = pandoc.Span(block.content):walk({
        Emph = function(el) return el.content end,
        Strong = function(el) return el.content end
      }).content
      source[1] = pandoc.Str("(Source:")
      source:insert(pandoc.Str(")"))
      caption.content:insert(pandoc.Span({pandoc.Emph(source)},
        pandoc.Attr("", {"method-source"})))
    else
      result:insert(block)
    end
  end
  return result
end

-- Word uses "Caption:" as an editing label; the site keeps only its explanation.
local function strip_caption_label(span)
  if not span.classes:includes("method-caption") then return nil end
  local first = span.content[1]
  if first and first.t == "Str" and first.text:sub(1, 8):lower() == "caption:" then
    first.text = first.text:sub(9)
    if first.text == "" then
      span.content:remove(1)
      if span.content[1] and span.content[1].t == "Space" then
        span.content:remove(1)
      end
    end
  end
  -- This prose note uses ordinary text symbols, matching the surrounding caption.
  -- Leave the mathematical typesetting in the displayed AdaBoost equations intact.
  if pandoc.utils.stringify(span):match("^Each of the training markets starts with equal weight%.") then
    span = span:walk({
      Strong = function(el) return el.content end,
      Math = function(el)
        if el.text == "m" or el.text == "M" then return pandoc.Str(el.text) end
        if el.text == "\\alpha_{m}" then
          return {pandoc.Str("α"), pandoc.Subscript({pandoc.Str("m")})}
        end
        if el.text == "Z_{m}" then
          return {pandoc.Str("Z"), pandoc.Subscript({pandoc.Str("m")})}
        end
      end
    })
  end
  return span
end

-- A standalone Word equation note may arrive as a plain caption paragraph.
local function format_caption_paragraph(paragraph)
  if not quarto.doc.is_format("html") then return nil end
  -- Match the surrounding prose font for inline R-squared.
  paragraph = paragraph:walk({Math = function(el)
    if el.mathtype == "InlineMath"
        and (el.text == "R^{2}" or el.text == "R^2"
          or el.text == "\\mathbf{R}^{\\mathbf{2}}") then
      return {pandoc.Str("R"), pandoc.Superscript({pandoc.Str("2")})}
    end
  end})
  -- Word can store an equation embedded in a caption as display math.
  -- Keep caption symbols in the sentence, including its closing punctuation.
  if pandoc.utils.stringify(paragraph):match("^Table %d+:") then
    return paragraph:walk({Math = function(el)
      if el.text == "\\mathbf{R}^{\\mathbf{2}}" or el.text == "R^{2}" then
        return {pandoc.Str("R"), pandoc.Superscript({pandoc.Str("2")})}
      end
      el.mathtype = "InlineMath"
      return el
    end})
  end
  local first = paragraph.content[1]
  if first and first.t == "Str" and first.text:lower() == "caption:" then
    local caption = pandoc.Span(paragraph.content, pandoc.Attr("", {"method-caption"}))
    caption = strip_caption_label(caption)
    return pandoc.Para({caption})
  end
  return paragraph
end

-- Use body-font text and semantic subscripts/superscripts for inline notation.
-- The HTML writer handles TeX accents and operators; display math stays intact.
local function regular_inline_math(math)
  if not quarto.doc.is_format("html") or math.mathtype ~= "InlineMath" then return nil end
  for _, command in ipairs({"mathbf", "boldsymbol", "bm"}) do
    math.text = math.text:gsub("\\" .. command .. "%s*(%b{})", "%1")
  end
  local html = pandoc.write(pandoc.Pandoc({pandoc.Plain({math})}), "html")
  html = html:gsub('class="math inline"', 'class="inline-math-text"'):gsub("%s+$", "")
  return pandoc.RawInline("html", html)
end

return {{Blocks = attach_figure_sources}, {Div = align_figure},
        {Blocks = attach_topic_heading}, {Para = format_caption_paragraph},
        {Span = strip_caption_label}, {Math = regular_inline_math}}
