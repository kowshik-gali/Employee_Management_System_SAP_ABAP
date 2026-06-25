FUNCTION z_emp_calculate_salary.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     REFERENCE(IV_EMP_ID) TYPE  ZDE_EMP_ID
*"     REFERENCE(IV_BASIC_PAY) TYPE  ZDE_BASIC_PAY
*"     REFERENCE(IV_CURR_CODE) TYPE  WAERS DEFAULT 'USD'
*"  EXPORTING
*"     REFERENCE(ES_SALARY) TYPE  ZEMP_SALARY
*"  EXCEPTIONS
*"      EMPLOYEE_NOT_FOUND
*"      EMPLOYEE_INACTIVE
*"      CALCULATION_FAILED
*"----------------------------------------------------------------------

  " 1. Verify Employee exists and is Active ('A')
  SELECT SINGLE status FROM zemp_master
    WHERE emp_id = @iv_emp_id
    INTO @DATA(lv_status).

  IF sy-subrc <> 0.
    RAISE employee_not_found.
  ENDIF.

  IF lv_status <> 'A'.
    RAISE employee_inactive.
  ENDIF.

  " 2. Calculate Payroll Components
  " Basic Pay is provided as importing parameter
  DATA(lv_basic)      = iv_basic_pay.
  " Allowances: 20% of Basic Pay
  DATA(lv_allowances) = iv_basic_pay * '0.20'.
  " Deductions: 10% of Basic Pay (Taxes/Benefits)
  DATA(lv_deductions) = iv_basic_pay * '0.10'.
  " Net Salary: Basic + Allowances - Deductions
  DATA(lv_net_salary) = ( lv_basic + lv_allowances ) - lv_deductions.

  " 3. Populate Work Area for Database Update
  es_salary-mandt        = sy-mandt.
  es_salary-emp_id       = iv_emp_id.
  es_salary-curr_code    = iv_curr_code.
  es_salary-basic_pay    = lv_basic.
  es_salary-allowances   = lv_allowances.
  es_salary-deductions   = lv_deductions.
  es_salary-net_salary   = lv_net_salary.
  es_salary-last_calc_on = sy-datum.

  " 4. Upsert (Modify) ZEMP_SALARY Table
  MODIFY zemp_salary FROM @es_salary.
  IF sy-subrc = 0.
    COMMIT WORK AND WAIT.
  ELSE.
    ROLLBACK WORK.
    RAISE calculation_failed.
  ENDIF.

ENDFUNCTION.
