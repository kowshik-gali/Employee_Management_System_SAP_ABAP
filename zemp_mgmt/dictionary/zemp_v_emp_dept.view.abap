*&---------------------------------------------------------------------*
*& Database View ZEMP_V_EMP_DEPT
*& Description: Inner Join View between ZEMP_MASTER and ZEMP_DEPT
*&---------------------------------------------------------------------*
VIEW zemp_v_emp_dept.

TABLES: zemp_master, zemp_dept.

JOIN CONDITIONS:
  zemp_master-mandt   = zemp_dept-mandt
  zemp_master-dept_id = zemp_dept-dept_id.

VIEW FIELDS:
  zemp_master-mandt,
  zemp_master-emp_id,
  zemp_master-first_name,
  zemp_master-last_name,
  zemp_master-dept_id,
  zemp_dept-dept_name,
  zemp_dept-cost_center,
  zemp_master-status.
