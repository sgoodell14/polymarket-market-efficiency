-- Link the displayed examples to their complete predictor rows, including after
-- a fresh Word import. Outcomes remain separate from these input downloads.
local samples = {
  linear = {original = "linear_regression_original_sample.csv", prepared = "linear_regression_prepared_sample.csv"},
  logistic = {original = "classification_original_sample.csv", prepared = "logistic_regression_prepared_sample.csv"},
  adaboost = {original = "classification_original_sample.csv", prepared = "adaboost_prepared_sample.csv"},
  gradient_boosting = {original = "gradient_boosting_original_sample.csv", prepared = "gradient_boosting_prepared_sample.csv"},
  xgboost = {original = "xgboost_original_sample.csv", prepared = "xgboost_prepared_sample.csv"}
}

local function download(label, filename)
  local link = pandoc.Link(label, "downloads/current/" .. filename,
    "Download all predictor values for the displayed sample markets",
    pandoc.Attr("", {}, {["download"] = filename}))
  return pandoc.Span({link}, pandoc.Attr("", {"preparation-table-title"}))
end

function Pandoc(doc)
  if not quarto.doc.is_format("html") then return nil end
  local title = pandoc.utils.stringify(doc.meta.title)
  if title ~= "Regression" and title ~= "AdaBoost" and title ~= "Gradient Boosting" and title ~= "XGBoost" then return nil end
  local model
  local result = pandoc.Blocks({})
  for _, block in ipairs(doc.blocks) do
    local text = block.t == "Para" and pandoc.utils.stringify(block) or ""
    if title == "XGBoost" and text == "XGBoost sample — original values" then
      block = pandoc.Para({download(text .. " (CSV)", samples.xgboost.original)})
    elseif title == "XGBoost" and text == "XGBoost sample — inputs prepared for validation" then
      block = pandoc.Para({download(text .. " (CSV)", samples.xgboost.prepared)})
    elseif title == "Gradient Boosting" and text == "Gradient boosting sample — original values" then
      block = pandoc.Para({download(text .. " (CSV)", samples.gradient_boosting.original)})
    elseif title == "Gradient Boosting" and text == "Gradient boosting sample — prepared model inputs" then
      block = pandoc.Para({download(text .. " (CSV)", samples.gradient_boosting.prepared)})
    elseif text == "Linear regression sample — original values" then
      model = "linear"
      block = pandoc.Para({download(text .. " (CSV)", samples[model].original)})
    elseif text == "Logistic regression sample — original values" then
      model = "logistic"
      block = pandoc.Para({download(text .. " (CSV)", samples[model].original)})
    elseif text == "Prepared model inputs" and model then
      block = pandoc.Para({download(text .. " (CSV)", samples[model].prepared)})
    elseif title == "AdaBoost" and text == "AdaBoost prepared training and testing examples" then
      result:insert(block)
      block = pandoc.Div({pandoc.Para({
        download("Original feature values (CSV)", samples.adaboost.original),
        pandoc.Space(), pandoc.Str("|"), pandoc.Space(),
        download("Prepared model inputs (CSV)", samples.adaboost.prepared)
      })}, pandoc.Attr("", {"preparation-downloads"}))
    end
    result:insert(block)
  end
  doc.blocks = result
  return doc
end
