FUNCTION z_emp_validate_registration.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     REFERENCE(IV_EMP_ID) TYPE  ZDE_EMP_ID
*"     REFERENCE(IV_DEPT_ID) TYPE  ZDE_DEPT_ID OPTIONAL
*"     REFERENCE(IV_DOB) TYPE  ZDE_DOB OPTIONAL
*"  EXPORTING
*"     REFERENCE(EV_VALID) TYPE  ABAP_BOOL
*"  EXCEPTIONS
*"      EMPLOYEE_EXISTS
*"      INVALID_DEPARTMENT
*"      INVALID_AGE
*"----------------------------------------------------------------------

  " Initialize export parameter
  ev_valid = abap_false.

  " 1. Check if Employee ID already exists in ZEMP_MASTER
  SELECT SINGLE emp_id FROM zemp_master
    WHERE emp_id = @iv_emp_id
    INTO @DATA(lv_existing_id).

  IF sy-subrc = 0.
    RAISE employee_exists.
  ENDIF.

  " 2. If Department ID is provided, verify it exists in ZEMP_DEPT
  IF iv_dept_id IS NOT INITIAL.
    SELECT SINGLE dept_id FROM zemp_dept
      WHERE dept_id = @iv_dept_id
      INTO @DATA(lv_existing_dept).

    IF sy-subrc <> 0.
      RAISE invalid_department.
    ENDIF.
  ENDIF.

  " 3. If DOB is provided, validate age is >= 18 years
  IF iv_dob IS NOT INITIAL.
    " Calculate age difference in days (approximate for 18 years = 6570 days)
    DATA(lv_age_days) = sy-datum - iv_dob.
    IF lv_age_days < 6570 OR iv_dob > sy-datum.
      RAISE invalid_age.
    ENDIF.
  ENDIF.

  " If all validations pass
  ev_valid = abap_true.

ENDFUNCTION.
