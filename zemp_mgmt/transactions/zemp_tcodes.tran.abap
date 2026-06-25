*&---------------------------------------------------------------------*
*& Transaction Code Registry (SE93)
*& Package: ZEMP_MGMT
*&---------------------------------------------------------------------*

1. T-Code: ZEMP_MAINTAIN
   Type:   Dialog Transaction
   Program: SAPMZEMP_MAINTAIN
   Screen:  1000
   Text:    Employee Master Data Maintenance

2. T-Code: ZEMP_DEPT
   Type:   Report Transaction
   Program: ZEMP_DEPT_MAINTENANCE
   Screen:  1000
   Text:    Department Master & Test Data Seeder

3. T-Code: ZEMP_SEARCH
   Type:   Report Transaction
   Program: ZEMP_SEARCH_ALV_REPORT
   Screen:  1000
   Text:    Multi-Criteria Employee Search ALV

4. T-Code: ZEMP_PAYSLIP
   Type:   Report Transaction
   Program: ZEMP_PAYSLIP_DRIVER
   Screen:  1000
   Text:    Salary Calculation & Pay Slip Driver
