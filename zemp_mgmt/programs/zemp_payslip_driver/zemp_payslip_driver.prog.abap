*&---------------------------------------------------------------------*
*& Report ZEMP_PAYSLIP_DRIVER
*&---------------------------------------------------------------------*
*& Description: Salary Calculation & Smart Form Pay Slip Driver
*& Package:     ZEMP_MGMT
*& T-Code:      ZEMP_PAYSLIP
*& Target:      SAP NetWeaver 7.5 / S/4HANA
*&---------------------------------------------------------------------*
REPORT zemp_payslip_driver MESSAGE-ID zemp_msg.

*----------------------------------------------------------------------*
*       TABLES DECLARATION
*----------------------------------------------------------------------*
TABLES: zemp_master.

*----------------------------------------------------------------------*
*       CLASS lcl_payslip_manager DEFINITION
*----------------------------------------------------------------------*
CLASS lcl_payslip_manager DEFINITION FINAL.
  PUBLIC SECTION.
    METHODS:
      calculate_salary IMPORTING iv_emp_id    TYPE zde_emp_id
                                 iv_basic     TYPE zde_basic_pay
                                 iv_curr      TYPE waers,
      generate_payslip IMPORTING iv_emp_id    TYPE zde_emp_id
                                 iv_pay_period TYPE char20.
ENDCLASS.

*----------------------------------------------------------------------*
*       CLASS lcl_payslip_manager IMPLEMENTATION
*----------------------------------------------------------------------*
CLASS lcl_payslip_manager IMPLEMENTATION.

  METHOD calculate_salary.
    DATA: ls_salary TYPE zemp_salary.

    " Call calculation FM
    CALL FUNCTION 'Z_EMP_CALCULATE_SALARY'
      EXPORTING
        iv_emp_id          = iv_emp_id
        iv_basic_pay       = iv_basic
        iv_curr_code       = iv_curr
      IMPORTING
        es_salary          = ls_salary
      EXCEPTIONS
        employee_not_found = 1
        employee_inactive  = 2
        calculation_failed = 3
        OTHERS             = 4.

    IF sy-subrc = 1.
      MESSAGE e005(zemp_msg) WITH iv_emp_id. " Employee &1 does not exist.
    ELSEIF sy-subrc = 2.
      MESSAGE e014(zemp_msg) WITH iv_emp_id. " Employee &1 is inactive. Action not allowed.
    ELSEIF sy-subrc = 3 OR sy-subrc = 4.
      MESSAGE e000(zemp_msg) WITH 'Salary calculation failed for employee' iv_emp_id '' ''.
    ELSE.
      " Salary details for employee &1 updated.
      MESSAGE s008(zemp_msg) WITH iv_emp_id.
      WRITE: / '--- SALARY CALCULATION SUCCESSFUL ---'.
      WRITE: / 'Employee ID :', ls_salary-emp_id.
      WRITE: / 'Basic Pay   :', ls_salary-basic_pay,   ls_salary-curr_code.
      WRITE: / 'Allowances  :', ls_salary-allowances,  ls_salary-curr_code.
      WRITE: / 'Deductions  :', ls_salary-deductions,  ls_salary-curr_code.
      WRITE: / 'Net Salary  :', ls_salary-net_salary,  ls_salary-curr_code.
    ENDIF.
  ENDMETHOD.

  METHOD generate_payslip.
    DATA: ls_payslip   TYPE zemp_s_payslip,
          lv_fm_name   TYPE rs38l_fnam,
          ls_control   TYPE ssfctrlop,
          ls_output    TYPE ssfcomop.

    " 1. Modern Open SQL 3-Table Join to construct Smart Form Interface Structure
    SELECT SINGLE m~emp_id,
                  m~first_name,
                  m~last_name,
                  d~dept_name,
                  d~cost_center,
                  s~curr_code,
                  s~basic_pay,
                  s~allowances,
                  s~deductions,
                  s~net_salary
      FROM zemp_master AS m
      INNER JOIN zemp_dept AS d
        ON m~dept_id = d~dept_id
      INNER JOIN zemp_salary AS s
        ON m~emp_id = s~emp_id
      WHERE m~emp_id = @iv_emp_id
      INTO @DATA(ls_data).

    IF sy-subrc <> 0.
      MESSAGE e005(zemp_msg) WITH iv_emp_id. " Employee &1 does not exist.
    ENDIF.

    " 2. Populate Smart Form Interface Structure
    ls_payslip-emp_id      = ls_data-emp_id.
    ls_payslip-full_name   = |{ ls_data-first_name } { ls_data-last_name }|.
    ls_payslip-dept_name   = ls_data-dept_name.
    ls_payslip-cost_center = ls_data-cost_center.
    ls_payslip-pay_period  = iv_pay_period.
    ls_payslip-curr_code   = ls_data-curr_code.
    ls_payslip-basic_pay   = ls_data-basic_pay.
    ls_payslip-allowances  = ls_data-allowances.
    ls_payslip-deductions  = ls_data-deductions.
    ls_payslip-net_salary  = ls_data-net_salary.

    " 3. Determine Dynamic Smart Form Function Module Name
    CALL FUNCTION 'SSF_FUNCTION_MODULE_NAME'
      EXPORTING
        formname           = 'ZEMP_SF_PAYSLIP'
      IMPORTING
        fm_name            = lv_fm_name
      EXCEPTIONS
        no_form            = 1
        no_function_module = 2
        OTHERS             = 3.

    IF sy-subrc <> 0.
      MESSAGE e013(zemp_msg) WITH iv_emp_id. " Smart Form generation failed for employee &1.
    ENDIF.

    " 4. Configure Control Parameters for Print Preview
    ls_control-no_dialog = abap_true.
    ls_control-preview   = abap_true.
    ls_output-tddest     = 'LP01'. " Default spool destination

    " 5. Call Generated Smart Form Function Module dynamically
    CALL FUNCTION lv_fm_name
      EXPORTING
        control_parameters = ls_control
        output_options     = ls_output
        is_payslip         = ls_payslip
      EXCEPTIONS
        formatting_error   = 1
        internal_error     = 2
        send_error         = 3
        user_canceled      = 4
        OTHERS             = 5.

    IF sy-subrc <> 0 AND sy-subrc <> 4.
      MESSAGE e013(zemp_msg) WITH iv_emp_id. " Smart Form generation failed.
    ELSEIF sy-subrc = 4.
      WRITE: / 'Action canceled by user.'.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
*       SELECTION-SCREEN DEFINITION
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_empid  TYPE zemp_master-emp_id OBLIGATORY,
              p_period TYPE char20 DEFAULT 'June 2026',
              p_calc   RADIOBUTTON GROUP g1 DEFAULT 'X' USER-COMMAND mod,
              p_print  RADIOBUTTON GROUP g1.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_bpay   TYPE zde_basic_pay DEFAULT '8500.00' MODIF ID c1,
              p_curr   TYPE waers         DEFAULT 'USD'     MODIF ID c1.
SELECTION-SCREEN END OF BLOCK b2.

*----------------------------------------------------------------------*
*       AT SELECTION-SCREEN OUTPUT
*----------------------------------------------------------------------*
AT SELECTION-SCREEN OUTPUT.
  " Dynamic screen modification to hide Basic Pay & Currency in Print mode
  LOOP AT SCREEN.
    IF p_print = 'X' AND screen-group1 = 'C1'.
      screen-input = 0.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

*----------------------------------------------------------------------*
*       START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.
  " Instantiate local payslip manager class
  DATA(lo_payslip_manager) = NEW lcl_payslip_manager( ).

  IF p_calc = 'X'.
    lo_payslip_manager->calculate_salary( iv_emp_id = p_empid
                                          iv_basic  = p_bpay
                                          iv_curr   = p_curr ).
  ELSEIF p_print = 'X'.
    lo_payslip_manager->generate_payslip( iv_emp_id    = p_empid
                                          iv_pay_period = p_period ).
  ENDIF.
