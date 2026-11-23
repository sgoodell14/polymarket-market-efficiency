-- Keep older notebook URLs pointing to the site's readable HTML notebooks.
local notebooks = {
  ["downloads/current/eda-visualization-notebook.ipynb"] = "downloads/current/02_eda.html",
  ["downloads/current/03_clustering.ipynb"] = "downloads/current/03_clustering.html",
  ["downloads/current/04_pca.ipynb"] = "downloads/current/04_pca.html"
}

function Link(link)
  if not quarto.doc.is_format("html") then return nil end
  local path = notebooks[link.target]
  if not path then return nil end
  link.target = path
  link.title = "View the saved notebook with code and outputs"
  return link
end

local function is_notebook_reference(block, target)
  if not block or block.t ~= "Div"
      or not block.classes:includes("section-references")
      or #block.content ~= 1 or block.content[1].t ~= "Para" then
    return false
  end
  for _, inline in ipairs(block.content[1].content) do
    if inline.t == "Link" and inline.target == target then return true end
  end
  return false
end

-- Keep the regression notebook links on consecutive lines after every Word import.
function Blocks(blocks)
  if not quarto.doc.is_format("html") then return nil end
  local result = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    local previous = result[#result]
    if is_notebook_reference(previous, "downloads/current/07_linear_regression.html")
        and is_notebook_reference(block, "downloads/current/08_logistic_regression.html") then
      previous.content[1].content:insert(pandoc.LineBreak())
      previous.content[1].content:extend(block.content[1].content)
      previous.classes:insert("regression-notebook-links")
    else
      result:insert(block)
    end
  end
  return result
end
