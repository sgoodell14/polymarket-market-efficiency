-- Apply presentation at render time so fresh Word transfers keep the layout.
-- Match semantic headers, not table order or Markdown separator lengths.
local layouts = {
  ["field|linear regression|logistic regression"] = {
    class = "table-features", widths = {20, 40, 40}, label = "Regression predictors and targets"
  },
  ["target|training label|testing label"] = {
    class = "table-split", widths = {50, 25, 25}, label = "Labels stored separately from model inputs"
  },
  ["item|value"] = {
    class = "table-features", widths = {25, 75}, label = "Model preparation and settings"
  },
  ["predictor|unit or reference|coefficient (pp)"] = {
    class = "table-features", widths = {43, 37, 20}, label = "Linear regression coefficients"
  },
  ["predictor|unit or reference|coefficient|odds ratio"] = {
    class = "table-features", widths = {39, 31, 15, 15}, label = "Logistic regression coefficients and odds ratios"
  },
  ["forecast or model|accuracy|brier|loss precision|loss recall|loss f1"] = {
    class = "table-metrics", widths = {30, 14, 14, 14, 14, 14}, label = "Held-out classification comparison"
  },
  ["method|markets flagged|actual losses caught|accuracy|loss precision|loss recall|loss f1"] = {
    class = "table-metrics", extra_class = "table-ranking", widths = {20, 14, 20, 10, 14, 12, 10}, label = "Exploratory proportional loss flagging on pooled validation predictions"
  },
  ["feature set|stumps|learning rate|accuracy|brier|loss f1"] = {
    class = "table-metrics", widths = {35, 10, 15, 14, 13, 13}, label = "Original and expanded model validation"
  },
  ["stumps|learning rate|accuracy|brier|loss precision|loss recall|loss f1"] = {
    class = "table-metrics", widths = {12, 14, 15, 14, 15, 15, 15}, label = "AdaBoost validation settings"
  },
  ["feature set|stumps|learning rate|accuracy|brier|loss precision|loss recall|loss f1"] = {
    class = "table-tuning", widths = {14, 10, 12, 12, 10, 14, 14, 14},
    label = "All AdaBoost validation settings", expandable = true
  },
  ["c|accuracy|brier|loss precision|loss recall|loss f1"] = {
    class = "table-metrics", widths = {12, 18, 16, 18, 18, 18}, label = "Logistic regression validation settings"
  },
  ["trees|learning rate|accuracy|brier|loss precision|loss recall|loss f1"] = {
    class = "table-tuning", widths = {10, 14, 14, 13, 17, 16, 16},
    label = "Gradient boosting validation settings", expandable = true
  },
  ["feature set|trees|learning rate|accuracy|brier|loss precision|loss recall|loss f1"] = {
    class = "table-tuning", widths = {14, 8, 12, 12, 11, 15, 14, 14},
    label = "All gradient boosting validation settings", expandable = true
  },
  ["trees|learning rate|depth|lambda|win weight|accuracy|brier|loss f1"] = {
    class = "table-metrics", widths = {10, 14, 10, 11, 13, 16, 13, 13}, label = "XGBoost validation settings"
  },
  ["partition|markets|favorite wins|favorite losses"] = {
    class = "table-metrics", widths = {40, 20, 20, 20}, label = "Model data partitions"
  },
  ["setting|values evaluated|selected value"] = {
    class = "table-features", widths = {32, 43, 25}, label = "XGBoost tuning parameters"
  },
  ["features|trees|validation accuracy|validation brier|additional correct markets"] = {
    class = "table-metrics", widths = {40, 10, 17, 15, 18}, label = "Individual feature validation comparisons"
  },
  ["source|information collected"] = {
    class = "table-sources", widths = {18, 82}, label = "API sources"
  },
  ["topic|event boundary"] = {
    class = "table-boundaries", widths = {16, 84}, label = "Event boundaries"
  },
  ["topic|market (id)|reason for exclusion"] = {
    class = "table-exclusions", widths = {14, 36, 50}, label = "Exclusion examples"
  },
  ["table|rows|granularity"] = {
    class = "table-datasets", widths = {20, 14, 66}, label = "Prepared datasets"
  },
  ["feature|transformation|definition"] = {
    class = "table-features", widths = {25, 18, 57}, label = "Modeling feature definitions"
  },
  ["feature|transformation|definition|model inclusion"] = {
    class = "table-features", widths = {21, 16, 45, 18}, label = "Modeling feature definitions"
  },
  ["predictor|definition|model representation"] = {
    class = "table-features", widths = {20, 50, 30}, label = "Decision tree predictor definitions"
  },
  ["predictor|definition|model representation|retained in final model"] = {
    class = "table-features", widths = {20, 43, 23, 14}, label = "AdaBoost predictor definitions and model inclusion"
  },
  ["component|variance explained (%)|cumulative variance (%)"] = {
    class = "table-pca-variance", widths = {26, 37, 37}, label = "PCA explained variance"
  },
  ["row|distinct wallets|trade count|trading activity per day ($)|average trade value ($)|wallet concentration (hhi)|forecast certainty|price movement per hour (pp)"] = {
    class = "table-model-sample", widths = {5, 12, 10, 16, 14, 15, 12, 16}, label = "Market feature sample"
  },
  ["row|distinct wallets|trade count|trading activity per day|average trade value|wallet concentration (hhi)|forecast certainty|price movement per hour"] = {
    class = "table-model-sample", widths = {5, 12, 10, 16, 14, 15, 12, 16}, label = "Prepared market feature sample"
  }
}

-- A paragraph after a table is not necessarily its caption.
-- Mark only numbered captions, preserving their text and inline formatting.
function Para(paragraph)
  if not quarto.doc.is_format("html") then return nil end
  if pandoc.utils.stringify(paragraph):match("^Table%s+%d+:") then
    return pandoc.Para({pandoc.Span(paragraph.content,
      pandoc.Attr("", {"table-caption"}))})
  end
end

function Table(tbl)
  if not quarto.doc.is_format("html") or #tbl.head.rows ~= 1 then return nil end
  local headers = {}
  for _, cell in ipairs(tbl.head.rows[1].cells) do
    local text = pandoc.utils.stringify(cell.contents):lower()
    headers[#headers + 1] = text:gsub("%s+", " "):match("^%s*(.-)%s*$")
  end
  -- The Word regression table uses literal TeX text for its R-squared heading.
  if table.concat(headers, "|") == "model|rmse (pp)|$r^{2}$" then
    tbl.head.rows[1].cells[3].contents = {pandoc.Plain({
      pandoc.Str("R"), pandoc.Superscript({pandoc.Str("2")})
    })}
    return tbl
  end
  local layout = layouts[table.concat(headers, "|")]
  if not layout and #headers == 3 and headers[1] == "feature"
      and headers[2]:match("^training market %d+$")
      and headers[3]:match("^testing market %d+$") then
    layout = {class = "table-split", widths = {50, 25, 25}, label = "Training and testing examples"}
  end
  if not layout and #headers == 4 and headers[1] == "feature"
      and headers[2]:match("^fitting market %d+$")
      and headers[3]:match("^validation market %d+$")
      and headers[4]:match("^testing market %d+$") then
    layout = {class = "table-split", widths = {43, 19, 19, 19}, label = "Fitting, validation and testing examples"}
  end
  if not layout and #headers == 4 and headers[1] == "feature"
      and headers[2]:match("^market %d+$") and headers[3]:match("^market %d+$")
      and headers[4]:match("^market %d+$") then
    layout = {class = "table-nb-sample", widths = {49, 17, 17, 17}, label = "Naive Bayes market sample"}
  end
  if not layout and table.concat(headers, "|") == "feature|categories|definition" then
    layout = {class = "table-features", widths = {23, 27, 50}, label = "Naive Bayes feature definitions"}
  end
  if not layout or #tbl.colspecs ~= #layout.widths then return nil end
  local widths = layout.widths
  if layout.class == "table-model-sample" then
    -- Omit the display-only row index, preserving the seven feature values.
    local function remove_index(rows)
      for _, row in ipairs(rows) do row.cells:remove(1) end
    end
    remove_index(tbl.head.rows)
    for _, body in ipairs(tbl.bodies) do
      remove_index(body.head)
      remove_index(body.body)
    end
    remove_index(tbl.foot.rows)
    tbl.colspecs:remove(1)
    widths = {12, 10, 17, 14, 19, 12, 16}
  end
  local specs = {}
  for i, width in ipairs(widths) do
    specs[i] = {tbl.colspecs[i][1], width / 100}
  end
  tbl.colspecs = specs
  -- Quarto's automatic link-table rule otherwise discards explicit widths.
  tbl.attributes["tbl-colwidths"] = "true"
  tbl.classes:insert("content-table")
  tbl.classes:insert(layout.class)
  if layout.extra_class then tbl.classes:insert(layout.extra_class) end
  -- Keep narrow screens readable without making the whole page scroll sideways.
  local scroll = pandoc.Div({tbl}, pandoc.Attr("", {"table-scroll"}, {
    ["tabindex"] = "0", ["role"] = "region", ["aria-label"] = layout.label
  }))
  if layout.expandable then
    -- Share the five-row preview control used by prepared model inputs.
    -- All rows remain available without JavaScript and in print.
    return pandoc.Div({scroll},
      pandoc.Attr(table.concat(headers, "|") == "feature set|stumps|learning rate|accuracy|brier|loss precision|loss recall|loss f1"
        and "adaboost-all-tuning-results"
        or (table.concat(headers, "|") == "feature set|trees|learning rate|accuracy|brier|loss precision|loss recall|loss f1"
          and "gradient-boosting-all-tuning-results" or ""), {"tuning-results-block"}))
  end
  return scroll
end
