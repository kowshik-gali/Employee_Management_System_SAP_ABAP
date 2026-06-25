*&---------------------------------------------------------------------*
*& Smart Form Technical Specification: ZEMP_SF_PAYSLIP
*& Transaction: SMARTFORMS
*&---------------------------------------------------------------------*

FORM INTERFACE:
  is_payslip TYPE zemp_s_payslip

GLOBAL DEFINITIONS:
  gv_date TYPE sy-datum

INITIALIZATION:
  gv_date = sy-datum.

*&---------------------------------------------------------------------*
*& NODE HIERARCHY & WINDOW LAYOUT
*&---------------------------------------------------------------------*
[Page] PAGE1 (Master Page)
  │
  ├── [Window] HEADER_WINDOW (Upper Top)
  │    └── [Text] HEADER_TEXT ("EMPLOYEE MONTHLY PAY SLIP" - Font: Helvetica 16pt Bold)
  │
  ├── [Window] INFO_WINDOW (Upper Right)
  │    ├── [Text] EMP_DETAILS ("Employee ID: &IS_PAYSLIP-EMP_ID& | Name: &IS_PAYSLIP-FULL_NAME&")
  │    └── [Text] ORG_DETAILS ("Dept: &IS_PAYSLIP-DEPT_NAME& | Period: &IS_PAYSLIP-PAY_PERIOD&")
  │
  ├── [Main Window] MAIN_WINDOW (Center)
  │    └── [Table] SALARY_TABLE (Template: 2 Columns - Description [60%], Amount [40%])
  │         ├── [Header] HEADER_ROW ("Salary Component" | "Amount (&IS_PAYSLIP-CURR_CODE&)")
  │         ├── [Main Area] ROW_1   ("Basic Salary"     | "&IS_PAYSLIP-BASIC_PAY&")
  │         ├── [Main Area] ROW_2   ("Allowances"       | "+ &IS_PAYSLIP-ALLOWANCES&")
  │         ├── [Main Area] ROW_3   ("Deductions"       | "- &IS_PAYSLIP-DEDUCTIONS&")
  │         └── [Footer]    TOTAL   ("NET SALARY"       | "&IS_PAYSLIP-NET_SALARY&" - Bold)
  │
  └── [Window] FOOTER_WINDOW (Bottom Center)
       └── [Text] DISCLAIMER ("Computer generated document. No signature required. Generated on &GV_DATE&")
