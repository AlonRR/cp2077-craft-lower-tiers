import plan


def test_report_gives_the_counts_a_tester_should_read(capsys):
    plan.main(["--kind", "item", "--have", "0,90,40,2,0", "--need", "0,0,12,5,0"])
    out = capsys.readouterr().out
    assert "after a normal craft:    0,90,13,0,0" in out
    assert "after a refunded craft:  0,90,25,5,0" in out
    assert "Tier 4 row: 3 made from 15 Tier 3" in out


def test_report_says_when_it_cannot_be_covered(capsys):
    plan.main(["--kind", "upgrade", "--have", "4,0,0", "--need", "0,1,0"])
    assert "NOT COVERED" in capsys.readouterr().out
