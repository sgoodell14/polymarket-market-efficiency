/* Presentation shortcuts are available only on the local preview. */
(() => {
  if (!["localhost", "127.0.0.1", "::1", "[::1]"].includes(location.hostname)) return;

  const destinations = {
    1: "Conclusions.html#what-information-did-the-markets-already-capture",
    2: "DataPrep_EDA.html#presentation-wallet-participation",
    3: "XGBoost.html#feature-importance",
    4: "XGBoost.html#individual-features-beyond-market-probability",
    5: "Regression.html#logistic-regression-test-set-results",
    6: "Clustering.html#results",
    7: "Regression.html#linear-regression-test-set-results",
    8: "Conclusions.html#limitations-future-research-and-what-remains-unanswered",
    9: "Conclusions.html#limitations-future-research-and-what-remains-unanswered",
    10: "XGBoost.html#presentation-model-comparison"
  };

  const main = document.querySelector("main");
  if (!main) return;

  // Give the two specific exhibits local anchors without changing the paper.
  const walletImage = main.querySelector('img[src*="08_wallet_density.png"]');
  if (walletImage) {
    (walletImage.closest("figure") || walletImage).id = "presentation-wallet-participation";
  }
  const comparisonTitle = [...main.querySelectorAll("p")].find(
    paragraph => paragraph.textContent.trim() === "Final classification comparison"
  );
  if (comparisonTitle) comparisonTitle.id = "presentation-model-comparison";

  for (const [number, destination] of Object.entries(destinations)) {
    const section = document.getElementById(`research-question-${number}`);
    const heading = section?.querySelector("h3");
    if (!heading) continue;
    heading.querySelector(".anchorjs-link")?.remove();
    const link = document.createElement("a");
    const target = new URL(destination, location.href);
    target.searchParams.set("question", number);
    link.href = target.href;
    link.className = "presentation-question-link";
    link.title = `View analysis for question ${number}`;
    link.textContent = heading.textContent;
    heading.replaceChildren(link);
  }

  const number = new URL(location.href).searchParams.get("question");
  if (number && Object.hasOwn(destinations, number)) {
    const back = document.createElement("a");
    back.className = "presentation-return";
    back.href = `index.html#research-question-${number}`;
    back.textContent = `Back to question ${number}`;
    document.body.append(back);
  }

  // Wait for image dimensions before jumping to an exhibit far down the page.
  if (location.hash.startsWith("#presentation-")) {
    const showExhibit = () => document.getElementById(location.hash.slice(1))?.scrollIntoView();
    if (document.readyState === "complete") showExhibit();
    else window.addEventListener("load", showExhibit, { once: true });
  }
})();
