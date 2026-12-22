import plan


def test_report_gives_the_counts_a_tester_should_read(capsys):
    plan.main(["--kind", "item", "--have", "0,90,40,2,0", "--need", "0,0,12,5,0"])
    out = capsys.readouterr().out
    assert "after a normal craft:    0,70,0,0,0" in out
    assert "after a refunded craft:  0,70,12,5,0" in out
    assert "Tier 3 row: 30 more go to Tier 4; 2 made from 20 Tier 2" in out


def test_report_says_when_it_cannot_be_covered(capsys):
    plan.main(["--kind", "upgrade", "--have", "9,0,0", "--need", "0,1,0"])
    assert "NOT COVERED" in capsys.readouterr().out
