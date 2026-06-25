#!/usr/bin/env python3
"""
SAP ABAP Enterprise Simulation Engine
Project: Employee Management System (EMS)
Simulates SAP NetWeaver 7.5 Application Server execution, Open SQL, Dynpro screens, 
CL_SALV_TABLE ALV rendering, and Smart Form printing via SQLite and terminal UI.
"""

import sqlite3
import datetime
import sys

def print_separator(title):
    print("\n" + "="*80)
    print(f"--- SAP GUI SIMULATION: {title} ---".center(80))
    print("="*80)

def main():
    # Initialize mock SAP Database (SQLite)
    conn = sqlite3.connect(":memory:")
    cur = conn.cursor()

    # 1. Create DDIC Tables
    cur.execute("""
        CREATE TABLE zemp_dept (
            mandt TEXT DEFAULT '100',
            dept_id TEXT PRIMARY KEY,
            dept_name TEXT,
            cost_center TEXT,
            location TEXT
        )
    """)

    cur.execute("""
        CREATE TABLE zemp_master (
            mandt TEXT DEFAULT '100',
            emp_id TEXT PRIMARY KEY,
            first_name TEXT,
            last_name TEXT,
            dept_id TEXT,
            dob TEXT,
            date_joined TEXT,
            status TEXT,
            created_by TEXT,
            created_on TEXT,
            FOREIGN KEY(dept_id) REFERENCES zemp_dept(dept_id)
        )
    """)

    cur.execute("""
        CREATE TABLE zemp_salary (
            mandt TEXT DEFAULT '100',
            emp_id TEXT PRIMARY KEY,
            curr_code TEXT,
            basic_pay REAL,
            allowances REAL,
            deductions REAL,
            net_salary REAL,
            last_calc_on TEXT,
            FOREIGN KEY(emp_id) REFERENCES zemp_master(emp_id)
        )
    """)
    conn.commit()

    print("SAP NetWeaver 7.5 Application Server Initialized.")
    print("Database connection established (Client 100).")

    # =========================================================================
    # T-CODE: ZEMP_DEPT (Seed Initial Test Data)
    # =========================================================================
    print_separator("T-Code: ZEMP_DEPT | Report: ZEMP_DEPT_MAINTENANCE | Mode: P_SEED")
    
    # Seeding Departments
    departments = [
        ('100', 'IT01', 'Information Technology', 'CC_IT', 'New York'),
        ('100', 'HR01', 'Human Resources',        'CC_HR', 'Chicago'),
        ('100', 'FIN1', 'Corporate Finance',      'CC_FIN', 'New York'),
        ('100', 'SAL1', 'Global Sales',           'CC_SAL', 'San Francisco')
    ]
    cur.executemany("INSERT INTO zemp_dept VALUES (?, ?, ?, ?, ?)", departments)

    # Seeding Employees
    employees = [
        ('100', '10000001', 'John', 'Doe', 'IT01', '19850515', '20150601', 'A', 'SAPUser', '20260625'),
        ('100', '10000002', 'Jane', 'Smith', 'HR01', '19900822', '20180115', 'A', 'SAPUser', '20260625'),
        ('100', '10000003', 'Robert', 'Johnson', 'FIN1', '19781103', '20120301', 'A', 'SAPUser', '20260625'),
        ('100', '10000004', 'Emily', 'Davis', 'SAL1', '19920214', '20200701', 'I', 'SAPUser', '20260625')
    ]
    cur.executemany("INSERT INTO zemp_master VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)", employees)

    # Seeding Salaries
    salaries = [
        ('100', '10000001', 'USD', 8500.00, 1500.00, 1200.00, 8800.00, '20260625'),
        ('100', '10000002', 'USD', 7500.00, 1000.00, 950.00,  7550.00, '20260625'),
        ('100', '10000003', 'USD', 9500.00, 2000.00, 1500.00, 10000.00, '20260625'),
        ('100', '10000004', 'USD', 6500.00, 800.00,  700.00,  6600.00, '20260625')
    ]
    cur.executemany("INSERT INTO zemp_salary VALUES (?, ?, ?, ?, ?, ?, ?, ?)", salaries)
    conn.commit()

    print("--- INITIAL TEST DATA SEEDING COMPLETE ---")
    print("4 Departments inserted into ZEMP_DEPT.")
    print("4 Employees inserted into ZEMP_MASTER & ZEMP_SALARY.")
    print("System is fully primed for testing.")

    # =========================================================================
    # T-CODE: ZEMP_MAINTAIN (Module Pool - Register New Employee)
    # =========================================================================
    print_separator("T-Code: ZEMP_MAINTAIN | Module Pool: SAPMZEMP_MAINTAIN | Mode: REG")
    print("[Dynpro Screen 1000] User selects 'Register Employee'")
    print("[Dynpro Screen 1000] Entered Employee ID: 10000005")
    
    # Simulate FM Z_EMP_VALIDATE_REGISTRATION (Pre-check)
    new_emp_id = '10000005'
    cur.execute("SELECT emp_id FROM zemp_master WHERE emp_id = ?", (new_emp_id,))
    if cur.fetchone():
        print(f"MESSAGE E004(ZEMP_MSG): Employee {new_emp_id} already exists in the system.")
    else:
        print(f"[Function Module Z_EMP_VALIDATE_REGISTRATION] Employee ID {new_emp_id} is valid and available.")
        print("[Dynpro Screen 2000] Transitioning to Detail Screen...")
        print("[Dynpro Screen 2000] User enters: Michael Green | Dept: IT01 | DOB: 19950101 | Joined: 20260625 | Stat: A")
        print("[Dynpro Screen 2000] User clicks [SAVE] icon in application toolbar.")
        
        # Simulate Save
        cur.execute("INSERT INTO zemp_master VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                    ('100', new_emp_id, 'Michael', 'Green', 'IT01', '19950101', '20260625', 'A', 'HRADMIN', '20260625'))
        # Skeleton salary
        cur.execute("INSERT INTO zemp_salary VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                    ('100', new_emp_id, 'USD', 0.0, 0.0, 0.0, 0.0, '20260625'))
        conn.commit()
        print(f"MESSAGE S001(ZEMP_MSG): Employee {new_emp_id} successfully registered.")

    # =========================================================================
    # T-CODE: ZEMP_PAYSLIP (Calculate Salary for New Employee)
    # =========================================================================
    print_separator("T-Code: ZEMP_PAYSLIP | Driver: ZEMP_PAYSLIP_DRIVER | Mode: P_CALC")
    print(f"[Selection Screen] User enters Employee ID: {new_emp_id} | Basic Pay: 9000.00 | Curr: USD")
    print("[Selection Screen] User selects 'Calculate Salary' radio button and clicks Execute (F8).")
    
    # Simulate FM Z_EMP_CALCULATE_SALARY
    cur.execute("SELECT status FROM zemp_master WHERE emp_id = ?", (new_emp_id,))
    res = cur.fetchone()
    if not res:
        print(f"MESSAGE E005(ZEMP_MSG): Employee {new_emp_id} does not exist.")
    elif res[0] != 'A':
        print(f"MESSAGE E014(ZEMP_MSG): Employee {new_emp_id} is inactive. Action not allowed.")
    else:
        basic = 9000.00
        allowances = basic * 0.20
        deductions = basic * 0.10
        net = (basic + allowances) - deductions
        
        cur.execute("""
            UPDATE zemp_salary 
            SET basic_pay = ?, allowances = ?, deductions = ?, net_salary = ?, last_calc_on = ?
            WHERE emp_id = ?
        """, (basic, allowances, deductions, net, '20260625', new_emp_id))
        conn.commit()
        
        print(f"MESSAGE S008(ZEMP_MSG): Salary details for employee {new_emp_id} updated.")
        print("--- SALARY CALCULATION SUCCESSFUL ---")
        print(f"Employee ID : {new_emp_id}")
        print(f"Basic Pay   : {basic:,.2f} USD")
        print(f"Allowances  : {allowances:,.2f} USD (20%)")
        print(f"Deductions  : {deductions:,.2f} USD (10%)")
        print(f"Net Salary  : {net:,.2f} USD")

    # =========================================================================
    # T-CODE: ZEMP_SEARCH (OO ALV Report Display)
    # =========================================================================
    print_separator("T-Code: ZEMP_SEARCH | Report: ZEMP_SEARCH_ALV_REPORT | Object-Oriented ALV")
    print("[Selection Screen] User clicks Execute (F8) with default parameters (Status = 'A').")
    print("[S/4HANA Open SQL] Executing 3-Table Pushdown Join (ZEMP_MASTER + ZEMP_DEPT + ZEMP_SALARY)...")
    print("[CL_SALV_TABLE] Rendering ALV Grid Display...")
    print("\n" + "-"*110)
    print(f"{'EMP ID':<10} {'FIRST NAME':<12} {'LAST NAME':<12} {'DEPT':<6} {'DEPT NAME':<24} {'LOCATION':<15} {'JOIN DATE':<12} {'STAT':<5} {'NET SALARY':<12}")
    print("-" * 110)
    
    cur.execute("""
        SELECT m.emp_id, m.first_name, m.last_name, m.dept_id, d.dept_name, d.location, m.date_joined, m.status, s.curr_code, s.net_salary
        FROM zemp_master m
        INNER JOIN zemp_dept d ON m.dept_id = d.dept_id
        LEFT OUTER JOIN zemp_salary s ON m.emp_id = s.emp_id
        WHERE m.status = 'A'
        ORDER BY m.emp_id
    """)
    
    for row in cur.fetchall():
        emp_id, fname, lname, dept_id, dept_name, loc, join_date, stat, curr, net = row
        net_str = f"{net:,.2f} {curr}" if net is not None else f"0.00 {curr}"
        print(f"{emp_id:<10} {fname:<12} {lname:<12} {dept_id:<6} {dept_name:<24} {loc:<15} {join_date:<12} {stat:<5} {net_str:<12}")
    print("-" * 110)
    print("[ALV Toolbar Enabled: Sort | Filter | Export to Excel | Auto-Optimized Columns]")

    # =========================================================================
    # T-CODE: ZEMP_PAYSLIP (Smart Form Print Preview)
    # =========================================================================
    print_separator("T-Code: ZEMP_PAYSLIP | Smart Form: ZEMP_SF_PAYSLIP | Print Preview")
    print(f"[Selection Screen] User enters Employee ID: {new_emp_id} | Period: June 2026")
    print("[Selection Screen] User selects 'Print Pay Slip' radio button and clicks Execute (F8).")
    print("[SSF_FUNCTION_MODULE_NAME] Resolved dynamic Function Module: /1BCDWB/SF00000123")
    print("[Smart Forms] Opening Print Preview Window (Spool: LP01)...\n")
    
    # Fetch data for payslip
    cur.execute("""
        SELECT m.emp_id, m.first_name, m.last_name, d.dept_name, d.cost_center, s.curr_code, s.basic_pay, s.allowances, s.deductions, s.net_salary
        FROM zemp_master m
        INNER JOIN zemp_dept d ON m.dept_id = d.dept_id
        INNER JOIN zemp_salary s ON m.emp_id = s.emp_id
        WHERE m.emp_id = ?
    """, (new_emp_id,))
    ps = cur.fetchone()
    
    if ps:
        emp_id, fname, lname, dname, cctr, curr, basic, allw, ded, net = ps
        full_name = f"{fname} {lname}"
        
        print("+" + "-"*76 + "+")
        print(f"| {'EMPLOYEE MONTHLY PAY SLIP'.center(74)} |")
        print("+" + "-"*76 + "+")
        print(f"| Employee ID : {emp_id:<25} Department  : {dname:<25} |")
        print(f"| Full Name   : {full_name:<25} Cost Center : {cctr:<25} |")
        print(f"| Pay Period  : {'June 2026':<25} Currency    : {curr:<25} |")
        print("+" + "-"*76 + "+")
        print(f"| {'Salary Component':<45} | {'Amount':<26} |")
        print("+" + "-"*76 + "+")
        print(f"| {'Basic Salary':<45} | {f'{basic:,.2f}':>26} |")
        print(f"| {'Allowances (20%)':<45} | {f'+ {allw:,.2f}':>26} |")
        print(f"| {'Deductions (10%)':<45} | {f'- {ded:,.2f}':>26} |")
        print("+" + "-"*76 + "+")
        print(f"| {'NET PAYABLE SALARY':<45} | {f'{net:,.2f} {curr}':>26} |")
        print("+" + "-"*76 + "+")
        print(f"| Disclaimer: Computer generated document. No signature required.            |")
        print(f"| Generated on: {datetime.date.today().strftime('%B %d, %Y')} | Spool ID: 0000984712                    |")
        print("+" + "-"*76 + "+")

    print("\n[Simulation Finished Successfully. Closing SAP Session.]")

if __name__ == "__main__":
    main()
