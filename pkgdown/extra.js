// Wide tables and outputs (class .wide-block): the button opens the block as a floating panel over
// the page and closes it again; Esc closes it too. See .wide-block in extra.css.
document.addEventListener("click", function (e) {
  var b = e.target.closest(".wide-toggle");
  if (!b) return;
  var block = b.closest(".wide-block");
  var open = block.classList.toggle("fullview");
  document.body.classList.toggle("has-fullview", open);
  b.textContent = open ? "Close" : "Full-width view";
});
document.addEventListener("keydown", function (e) {
  if (e.key !== "Escape") return;
  document.querySelectorAll(".wide-block.fullview").forEach(function (block) {
    block.classList.remove("fullview");
    block.querySelector(".wide-toggle").textContent = "Full-width view";
  });
  document.body.classList.remove("has-fullview");
});