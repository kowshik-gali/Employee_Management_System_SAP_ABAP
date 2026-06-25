*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINF01
*& Description: Subroutines for Database Operations & Locking
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form PROCESS_PRE_REGISTRATION
*& Description: Pre-validates Employee ID for Registration
*&---------------------------------------------------------------------*
FORM process_pre_registration.
  " Clear global table work area
  CLEAR zemp_master.
  zemp_master-emp_id = gv_emp_id.

  " Call validation FM to ensure ID does not already exist
  CALL FUNCTION 'Z_EMP_VALIDATE_REGISTRATION'
    EXPORTING
      iv_emp_id          = gv_emp_id
    EXCEPTIONS
      employee_exists    = 1
      OTHERS             = 2.

  IF sy-subrc = 1.
    MESSAGE e004(zemp_msg) WITH gv_emp_id. " Employee &1 already exists.
  ELSEIF sy-subrc = 2.
    MESSAGE e000(zemp_msg) WITH 'Unknown error during validation.' '' '' ''.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form PROCESS_PRE_UPDATE
*& Description: Locks and loads existing record for Update
*&---------------------------------------------------------------------*
FORM process_pre_update.
  " 1. Enqueue (Lock) the employee record
  PERFORM enqueue_employee.

  " 2. Fetch existing data from database into Dynpro table work area
  SELECT SINGLE * FROM zemp_master
    WHERE emp_id = @gv_emp_id
    INTO @zemp_master.

  IF sy-subrc <> 0.
    PERFORM dequeue_employee.
    MESSAGE e005(zemp_msg) WITH gv_emp_id. " Employee &1 does not exist.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form PROCESS_PRE_DELETE
*& Description: Locks and loads existing record for Deletion
*&---------------------------------------------------------------------*
FORM process_pre_delete.
  " Same initial logic as update: lock and load data
  PERFORM process_pre_update.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form SAVE_EMPLOYEE_DATA
*& Description: Validates screen input and upserts ZEMP_MASTER
*&---------------------------------------------------------------------*
FORM save_employee_data.
  " 1. Mandatory field check
  IF zemp_master-first_name IS INITIAL OR zemp_master-last_name IS INITIAL OR zemp_master-dept_id IS INITIAL.
    MESSAGE e012(zemp_msg). " Mandatory fields are missing.
  ENDIF.

  " 2. Business Validations via FM (Department check & Age check)
  CALL FUNCTION 'Z_EMP_VALIDATE_REGISTRATION'
    EXPORTING
      iv_emp_id          = zemp_master-emp_id
      iv_dept_id         = zemp_master-dept_id
      iv_dob             = zemp_master-dob
    EXCEPTIONS
      employee_exists    = 1 " Ignored here since we are updating/saving
      invalid_department = 2
      invalid_age        = 3
      OTHERS             = 4.

  IF sy-subrc = 2.
    MESSAGE e006(zemp_msg) WITH zemp_master-dept_id. " Department &1 does not exist.
  ELSEIF sy-subrc = 3.
    MESSAGE e007(zemp_msg). " Please enter a valid Date of Birth.
  ENDIF.

  " 3. Set audit fields
  IF gv_action_mode = 'REG'.
    zemp_master-created_by = sy-uname.
    zemp_master-created_on = sy-datum.
  ENDIF.
  zemp_master-mandt = sy-mandt.

  " 4. Database Modification
  MODIFY zemp_master FROM @zemp_master.
  IF sy-subrc = 0.
    " Initialize skeleton salary record if new registration
    IF gv_action_mode = 'REG'.
      DATA(ls_salary) = VALUE zemp_salary(
        mandt        = sy-mandt
        emp_id       = zemp_master-emp_id
        curr_code    = 'USD'
        basic_pay    = '0.00'
        allowances   = '0.00'
        deductions   = '0.00'
        net_salary   = '0.00'
        last_calc_on = sy-datum
      ).
      INSERT zemp_salary FROM @ls_salary.
    ENDIF.

    COMMIT WORK AND WAIT.
    IF gv_locked = abap_true.
      PERFORM dequeue_employee.
    ENDIF.

    IF gv_action_mode = 'REG'.
      MESSAGE s001(zemp_msg) WITH zemp_master-emp_id. " Employee &1 successfully registered.
    ELSE.
      MESSAGE s002(zemp_msg) WITH zemp_master-emp_id. " Employee &1 master data successfully updated.
    ENDIF.
    LEAVE TO SCREEN 1000.
  ELSE.
    ROLLBACK WORK.
    MESSAGE e000(zemp_msg) WITH 'Database update failed.' '' '' ''.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form DELETE_EMPLOYEE_DATA
*& Description: Removes employee from Master and Salary tables
*&---------------------------------------------------------------------*
FORM delete_employee_data.
  " Delete from child table first (Salary)
  DELETE FROM zemp_salary WHERE emp_id = @gv_emp_id.
  
  " Delete from parent table (Master)
  DELETE FROM zemp_master WHERE emp_id = @gv_emp_id.

  IF sy-subrc = 0.
    COMMIT WORK AND WAIT.
    PERFORM dequeue_employee.
    MESSAGE s003(zemp_msg) WITH gv_emp_id. " Employee &1 successfully deleted.
    LEAVE TO SCREEN 1000.
  ELSE.
    ROLLBACK WORK.
    MESSAGE e000(zemp_msg) WITH 'Deletion failed.' '' '' ''.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form ENQUEUE_EMPLOYEE
*& Description: Sets Exclusive Lock on Employee Record
*&---------------------------------------------------------------------*
FORM enqueue_employee.
  CALL FUNCTION 'ENQUEUE_EZEMP_MASTER'
    EXPORTING
      mode_zemp_master = 'E'
      mandt            = sy-mandt
      emp_id           = gv_emp_id
    EXCEPTIONS
      foreign_lock     = 1
      system_failure   = 2
      OTHERS           = 3.

  IF sy-subrc = 1.
    " Lock on employee &1 failed. Being edited by &2.
    MESSAGE e009(zemp_msg) WITH gv_emp_id sy-msgv1.
  ELSEIF sy-subrc <> 0.
    MESSAGE e000(zemp_msg) WITH 'System failure during locking.' '' '' ''.
  ENDIF.

  gv_locked = abap_true.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form DEQUEUE_EMPLOYEE
*& Description: Releases Exclusive Lock on Employee Record
*&---------------------------------------------------------------------*
FORM dequeue_employee.
  CALL FUNCTION 'DEQUEUE_EZEMP_MASTER'
    EXPORTING
      mode_zemp_master = 'E'
      mandt            = sy-mandt
      emp_id           = gv_emp_id.

  gv_locked = abap_false.
ENDFORM.
