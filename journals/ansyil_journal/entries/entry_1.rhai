// Two pages in twig, every rune past the middle of its page reflected left to
// right. lib/ansyil writes them.

import "lib/ansyil" as ansyil;

for (page, n) in ansyil::first_entry() {
	journal_entry.add(new_page(#{ name: `entry_1_page_${n + 1}`, size: vec2(ansyil::W, ansyil::H) }).add(page.writing.commit_to_editor(`writing.${n + 1}`)));
}
