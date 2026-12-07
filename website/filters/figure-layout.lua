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
  -- Keep complete thoughts beside the conclusion illustrations. A short lead
  -- above the wide chart balances the remaining copy with its natural height.
  local conclusion_sides = {
    ["figure-conclusion-election"] = "right",
    ["figure-conclusion-importance"] = "left"
  }
  if conclusion_sides[figure.identifier] and block.content[2] then
    if figure.identifier == "figure-conclusion-importance" then
      figure.attributes["data-preview-caption"] =
        "Normalized gain from the selected full-training XGBoost model."
    end
    local copy = block.content[2]
    local result = pandoc.Blocks({})
    if figure.identifier == "figure-conclusion-importance" and copy.t == "Para" then
      for i, inline in ipairs(copy.content) do
        if i > 1 and inline.t == "Str" and inline.text == "Yet," then
          local lead, beside = pandoc.Inlines({}), pandoc.Inlines({})
          for j, item in ipairs(copy.content) do
            if j < i then lead:insert(item) else beside:insert(item) end
          end
          while #lead > 0 and lead[#lead].t == "Space" do lead:remove(#lead) end
          result:insert(pandoc.Para(lead))
          copy = pandoc.Para(beside)
          break
        end
      end
    end
    local pair = pandoc.Div({figure,
      pandoc.Div({copy}, pandoc.Attr("", {"conclusion-image-copy"}))},
      pandoc.Attr("", {"conclusion-image-pair", "conclusion-image-" .. conclusion_sides[figure.identifier]}))
    result:insert(pair)
    for i = 3, #block.content do result:insert(block.content[i]) end
    return result
  end
  -- XGBoost's wide diagram needs room for both panels. Keep the other
  -- overview explanations in complete columns, without float spillover.
  local overview_sides = { ["figure-48"] = "left", ["figure-49"] = "right" }
  if figure.identifier == "figure-47" or overview_sides[figure.identifier] then
    local copy = pandoc.Blocks({})
    for i = 2, #block.content do copy:insert(block.content[i]) end
    if figure.identifier == "figure-47" then
      local content = pandoc.Blocks({})
      if #copy >= 2 then content:insert(copy:remove(1)) end
      content:insert(figure)
      for _, paragraph in ipairs(copy) do content:insert(paragraph) end
      block.classes = pandoc.List({"method-prose", "method-prose-feature"})
      block.content = content
    else
      block.classes = pandoc.List({"method-prose", "method-prose-columns",
                                  "method-prose-" .. overview_sides[figure.identifier]})
      block.content = pandoc.Blocks({figure,
        pandoc.Div(copy, pandoc.Attr("", {"method-prose-copy"}))})
    end
    return block
  end
  if not block.classes:includes("method-prose-flow") then block.classes:insert("method-prose-flow") end
  if not figure.classes:includes("method-figure-float") then figure.classes:insert("method-figure-float") end
  return block
end

-- Place the two conclusion matrices beside the sentences comparing them.
-- The opening explanation stays above, and the trade-off paragraph below.
local function conclusion_comparison(blocks)
  if not quarto.doc.is_format("html") then return nil end
  local result = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    local first = block.t == "Div" and block.content[1] or nil
    local previous = result[#result]
    if first and first.identifier == "figure-conclusion-naive-bayes"
        and previous and previous.t == "Para" then
      for i, inline in ipairs(previous.content) do
        if inline.t == "Str" and inline.text == "Further," then
          local lead, beside = pandoc.Inlines({}), pandoc.Inlines({})
          for j, item in ipairs(previous.content) do
            if j < i then lead:insert(item) else beside:insert(item) end
          end
          while #lead > 0 and lead[#lead].t == "Space" do lead:remove(#lead) end
          result:remove(#result)
          result:insert(pandoc.Para(lead))
          block = pandoc.Div({
            pandoc.Div({pandoc.Para(beside)}, pandoc.Attr("", {"conclusion-image-copy"})),
            block
          }, pandoc.Attr("", {"conclusion-comparison"}))
          break
        end
      end
    end
    result:insert(block)
  end
  return result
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

return {{Blocks = attach_figure_sources}, {Div = align_figure}, {Blocks = conclusion_comparison},
        {Blocks = attach_topic_heading}, {Para = format_caption_paragraph},
        {Span = strip_caption_label}, {Math = regular_inline_math}}
