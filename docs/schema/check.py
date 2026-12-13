#!/usr/bin/env python3
"""Loads the three design schemas into in-memory SQLite and exercises the integrity rules."""
import pathlib
import sqlite3

HERE = pathlib.Path(__file__).parent


def load(name):
    db = sqlite3.connect(":memory:")
    db.executescript((HERE / name).read_text())
    return db


def refused(db, sql, expected):
    try:
        db.execute(sql)
    except sqlite3.DatabaseError as error:
        assert expected in str(error), f"wrong error: {error}"
        return
    raise AssertionError(f"accepted but should be refused: {sql}")


def main():
    for name in ("representative.sql", "license_admin.sql"):
        load(name)
    db = load("desktop.sql")
    run = db.executescript
    run("""
      INSERT INTO roles VALUES ('r','admin','م','Admin',1);
      INSERT INTO users(id,username,display_name,password_hash,role_id,created_at,updated_at) VALUES ('u','a','A','x','r',0,0);
      INSERT INTO units VALUES ('pc','قطعة','Piece','pc',0);
      INSERT INTO products(id,sku,name_ar,base_unit_id,status,created_at,updated_at) VALUES ('p','S1','منتج','pc','active',0,0);
      INSERT INTO batches VALUES ('b','p','-',NULL,0);
      INSERT INTO suppliers(id,name,updated_at) VALUES ('s','S',0);
      INSERT INTO warehouses(id,code,name,updated_at) VALUES ('w','W1','Main',0);
      INSERT INTO stock_accounts(id,kind,bucket,supplier_id) VALUES ('sup','supplier','external','s');
      INSERT INTO stock_accounts(id,kind,bucket,warehouse_id) VALUES ('wh','warehouse','sellable','w');
      INSERT INTO inventory_movements VALUES ('m1','receive','p','b',10,'sup','wh',NULL,'t','1',NULL,0,0,'u');
    """)
    qty = lambda a: db.execute("SELECT qty FROM stock_balances WHERE account_id=?", (a,)).fetchone()[0]
    assert (qty("wh"), qty("sup")) == (10, -10)

    # Overdraw is refused and leaves no trace of the movement.
    refused(db, "INSERT INTO inventory_movements VALUES ('m2','transfer','p','b',11,'wh','sup',NULL,'t','2',NULL,0,0,'u')",
            "insufficient_stock")
    assert qty("wh") == 10
    assert db.execute("SELECT count(*) FROM inventory_movements").fetchone()[0] == 1
    refused(db, "UPDATE inventory_movements SET qty=1", "append_only")
    refused(db, "DELETE FROM inventory_movements", "append_only")
    refused(db, "INSERT INTO stock_accounts(id,kind,bucket,warehouse_id) VALUES ('dup','warehouse','sellable','w')", "UNIQUE")

    run("""
      INSERT INTO representatives(id,code,user_id,updated_at) VALUES ('rep','R1','u',0);
      INSERT INTO registered_devices(id,device_code,public_key,platform,name,status,paired_at)
        VALUES ('d','D1',x'00','android','phone','active',0);
      INSERT INTO sync_operations VALUES ('o','d','rep',NULL,1,'expense',1,0,0,'{}','h',x'00','received',0);
    """)
    refused(db, "UPDATE sync_operations SET payload='x'", "immutable")
    db.execute("UPDATE sync_operations SET state='rejected'")
    refused(db, "INSERT INTO sync_operations VALUES ('o2','d','rep',NULL,1,'expense',1,0,0,'{}','h',x'00','received',0)", "UNIQUE")

    run("""
      INSERT INTO approval_requests(id,subject_type,subject_id,status,created_at) VALUES ('a','t','1','open',0);
      INSERT INTO trips VALUES ('t','T1','rep','w',NULL,'2026-01-01','settling',NULL,NULL,0);
      INSERT INTO daily_settlements(id,number,representative_id,trip_id,status,expected_cash) VALUES ('ds','1','rep','t','under_review',100);
      INSERT INTO settlement_discrepancies(id,settlement_id,kind,difference) VALUES ('x','ds','cash',-5);
    """)
    refused(db, "INSERT INTO approval_actions VALUES ('aa','a','reject','  ','u',0)", "CHECK")
    refused(db, "UPDATE daily_settlements SET status='approved'", "unresolved_discrepancy")
    db.execute("UPDATE settlement_discrepancies SET explanation='short', resolution='charge_representative'")
    db.execute("UPDATE daily_settlements SET status='approved'")
    assert db.execute("PRAGMA foreign_key_check").fetchall() == []
    tables = db.execute("SELECT count(*) FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'").fetchone()[0]
    print(f"OK: 3 schemas load; integrity checks pass; desktop tables={tables}")


if __name__ == "__main__":
    main()
