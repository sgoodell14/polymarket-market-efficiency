-- Present the author's numbered questions and answers as readable sections.
-- Apply at render time so the layout survives future Word imports.
function Pandoc(doc)
  if not quarto.doc.is_format("html") then return nil end
  local result = pandoc.Blocks({})
  local in_questions = false
  local question

  local function finish_question()
    if question then
      local heading = question:remove(1)
      local response = pandoc.Blocks({pandoc.Para({pandoc.Span("Response",
        pandoc.Attr("", {"research-response-label"}))})})
      response:extend(question)
      result:insert(pandoc.Div({heading,
        pandoc.Div(response, pandoc.Attr("", {"research-response"}))},
        pandoc.Attr("", {"research-question"})))
      question = nil
    end
  end

  for _, block in ipairs(doc.blocks) do
    if block.t == "Header" and block.level <= 2 then
      finish_question()
      local heading_text = pandoc.utils.stringify(block):lower()
      in_questions = heading_text == "research questions"
        or heading_text == "research questions: q&a"
        or heading_text == "q&a"
      result:insert(block)
    else
      local number
      if in_questions and block.t == "Para" then
        number = pandoc.utils.stringify(block):match("^(%d+)%.%s+.+%?$")
      end
      if number then
        finish_question()
        local heading_content = pandoc.Inlines({})
        for _, inline in ipairs(block.content) do
          if inline.t == "Strong" then
            heading_content:extend(inline.content)
          else
            heading_content:insert(inline)
          end
        end
        question = pandoc.Blocks({pandoc.Header(3, heading_content,
          pandoc.Attr("research-question-" .. number, {"research-question-title"}))})
      elseif question then
        question:insert(block)
      else
        result:insert(block)
      end
    end
  end
  finish_question()
  doc.blocks = result
  return doc
end
