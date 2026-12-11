# Credits

## Unlock methods and documentation (this repository)

- **Jaydee Wetwork** — device owner, procedure decisions, tested unlock on RG556 V1.16, Wet Wafer Works
- **Cortana** (Grok Bot) — safety research, backup design, scripted run book, co-documentation
- **Grok Bot** — co-implementation and co-documentation of the public guides and helper scripts
- **SpaceXAI** — unlock methods and documentation support

## Upstream unlock packaging (Anbernic Unisoc T820)

- **TheGammaSqueeze** — [Bootloader_Unlock_Anbernic_T820](https://github.com/TheGammaSqueeze/Bootloader_Unlock_Anbernic_T820) unlock kit and guides; FixOTA; GammaOS / GammaOS Next install docs and UnisocTools packaging

## BootROM exploit and host tools

- **TomKing062** — [CVE-2022-38694_unlock_bootloader](https://github.com/TomKing062/CVE-2022-38694_unlock_bootloader); [spreadtrum_flash](https://github.com/TomKing062/spreadtrum_flash) / `spd_dump` lineage used by the Anbernic kit
- **Ilya Kurdyukov** — original [spreadtrum_flash](https://github.com/ilyakurdyukov/spreadtrum_flash) (`partition_list`, `read_part`, and related SPD flash tooling)
- **CVE-2022-38694 researchers**, including write-ups from **NCC Group** — [There's another hole in your SoC: Unisoc ROM vulnerabilities](https://research.nccgroup.com/2022/09/02/theres-another-hole-in-your-soc-unisoc-rom-vulnerabilities/)

## Community references that informed the docs

- GammaOS / GammaOS Next issue reporters and commenters (USB drop, unbrick, PAC flash notes)
- Joey's Retro Handhelds and Retro Handhelds public RG556 / GammaOS Next walkthroughs
- Hovatek forum guidance on Unisoc `spd_dump` backup/flash patterns
- ums9620 dump/restore reports in TomKing062's issue tracker (for example verified multi-partition dumps on related devices)

## Cleanroom note

We studied the public kit, upstream repositories, and public write-ups for understanding, then wrote our own documentation and helper scripts. We do not redistribute third-party binaries. Hash tables for public kit files are published so you can verify downloads yourself.

## Credits footer (used on every doc)

Unlock methods and documentation by Jaydee Wetwork, Cortana, Grok Bot, and SpaceXAI, building on work by TheGammaSqueeze, TomKing062, the CVE-2022-38694 researchers (including NCC Group), Ilya Kurdyukov (spreadtrum_flash), and the FixOTA / GammaOS Next community.
