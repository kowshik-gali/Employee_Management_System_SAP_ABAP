*&---------------------------------------------------------------------*
*& Report ZEMP_DEPT_MAINTENANCE
*&---------------------------------------------------------------------*
*& Description: Department Master Data Maintenance & Test Data Seeder
*& Package:     ZEMP_MGMT
*& T-Code:      ZEMP_DEPT
*& Target:      SAP NetWeaver 7.5 / S/4HANA
*&---------------------------------------------------------------------*
REPORT zemp_dept_maintenance MESSAGE-ID zemp_msg.

*----------------------------------------------------------------------*
*       CLASS lcl_dept_manager DEFINITION
*----------------------------------------------------------------------*
CLASS lcl_dept_manager DEFINITION FINAL.
  PUBLIC SECTION.
    METHODS:
      display_department   IMPORTING iv_dept_id TYPE zde_dept_id,
      maintain_department  IMPORTING iv_dept_id TYPE zde_dept_id
                                     iv_name    TYPE zde_dept_name
                                     iv_costctr TYPE zde_cost_center
                                     iv_loc     TYPE zde_location,
      delete_department    IMPORTING iv_dept_id TYPE zde_dept_id,
      seed_initial_data.
ENDCLASS.

*----------------------------------------------------------------------*
*       CLASS lcl_dept_manager IMPLEMENTATION
*----------------------------------------------------------------------*
CLASS lcl_dept_manager IMPLEMENTATION.

  METHOD display_department.
    " Modern Open SQL query using inline declaration and @ host variable escaping
    SELECT SINGLE dept_id, dept_name, cost_center, location
      FROM zemp_dept
      WHERE dept_id = @iv_dept_id
      INTO @DATA(ls_dept).

    IF sy-subrc = 0.
      WRITE: / '--- Department Details ---'.
      WRITE: / 'Department ID   :', ls_dept-dept_id.
      WRITE: / 'Department Name :', ls_dept-dept_name.
      WRITE: / 'Cost Center     :', ls_dept-cost_center.
      WRITE: / 'Location        :', ls_dept-location.
    ELSE.
      " Department &1 does not exist in master table.
      MESSAGE e006(zemp_msg) WITH iv_dept_id.
    ENDIF.
  ENDMETHOD.

  METHOD maintain_department.
    " Using VALUE operator to construct the database work area
    DATA(ls_dept) = VALUE zemp_dept(
      mandt       = sy-mandt
      dept_id     = iv_dept_id
      dept_name   = iv_name
      cost_center = iv_costctr
      location    = iv_loc
    ).

    " MODIFY inserts if key doesn't exist, updates if key exists
    MODIFY zemp_dept FROM @ls_dept.
    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
      " Department &1 successfully saved.
      MESSAGE s011(zemp_msg) WITH iv_dept_id.
      WRITE: / 'Success: Department', iv_dept_id, 'has been updated/created in the system.'.
    ELSE.
      ROLLBACK WORK.
      " Generic error message
      MESSAGE e000(zemp_msg) WITH 'Database update failed for department' iv_dept_id '' ''.
    ENDIF.
  ENDMETHOD.

  METHOD delete_department.
    " Check if any active employees are linked to this department before deletion
    SELECT SINGLE emp_id FROM zemp_master
      WHERE dept_id = @iv_dept_id
      INTO @DATA(lv_emp_id).

    IF sy-subrc = 0.
      " Prevent deletion if foreign key dependency exists
      MESSAGE e000(zemp_msg) WITH 'Cannot delete dept. Employee' lv_emp_id 'is currently assigned.' ''.
    ENDIF.

    DELETE FROM zemp_dept WHERE dept_id = @iv_dept_id.
    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
      WRITE: / 'Success: Department', iv_dept_id, 'has been deleted.'.
    ELSE.
      ROLLBACK WORK.
      MESSAGE e006(zemp_msg) WITH iv_dept_id.
    ENDIF.
  ENDMETHOD.

  METHOD seed_initial_data.
    " 1. Construct and insert sample departments using modern VALUE syntax
    DATA(lt_dept) = VALUE zemp_dept_tab(
      ( mandt = sy-mandt dept_id = 'IT01' dept_name = 'Information Technology' cost_center = 'CC_IT'   location = 'New York' )
      ( mandt = sy-mandt dept_id = 'HR01' dept_name = 'Human Resources'        cost_center = 'CC_HR'   location = 'Chicago' )
      ( mandt = sy-mandt dept_id = 'FIN1' dept_name = 'Corporate Finance'      cost_center = 'CC_FIN'  location = 'New York' )
      ( mandt = sy-mandt dept_id = 'SAL1' dept_name = 'Global Sales'           cost_center = 'CC_SAL'  location = 'San Francisco' )
    ).

    " 2. Construct and insert sample employees
    DATA(lt_master) = VALUE zemp_master_tab(
      ( mandt = sy-mandt emp_id = '10000001' first_name = 'John'   last_name = 'Doe'      dept_id = 'IT01' dob = '19850515' date_joined = '20150601' status = 'A' created_by = sy-uname created_on = sy-datum )
      ( mandt = sy-mandt emp_id = '10000002' first_name = 'Jane'   last_name = 'Smith'    dept_id = 'HR01' dob = '19900822' date_joined = '20180115' status = 'A' created_by = sy-uname created_on = sy-datum )
      ( mandt = sy-mandt emp_id = '10000003' first_name = 'Robert' last_name = 'Johnson'  dept_id = 'FIN1' dob = '19781103' date_joined = '20120301' status = 'A' created_by = sy-uname created_on = sy-datum )
      ( mandt = sy-mandt emp_id = '10000004' first_name = 'Emily'  last_name = 'Davis'    dept_id = 'SAL1' dob = '19920214' date_joined = '20200701' status = 'I' created_by = sy-uname created_on = sy-datum )
    ).

    " 3. Construct and insert sample salary records
    DATA(lt_salary) = VALUE zemp_salary_tab(
      ( mandt = sy-mandt emp_id = '10000001' curr_code = 'USD' basic_pay = '8500.00' allowances = '1500.00' deductions = '1200.00' net_salary = '8800.00' last_calc_on = sy-datum )
      ( mandt = sy-mandt emp_id = '10000002' curr_code = 'USD' basic_pay = '7500.00' allowances = '1000.00' deductions = '950.00'  net_salary = '7550.00' last_calc_on = sy-datum )
      ( mandt = sy-mandt emp_id = '10000003' curr_code = 'USD' basic_pay = '9500.00' allowances = '2000.00' deductions = '1500.00' net_salary = '10000.00' last_calc_on = sy-datum )
      ( mandt = sy-mandt emp_id = '10000004' curr_code = 'USD' basic_pay = '6500.00' allowances = '800.00'  deductions = '700.00'  net_salary = '6600.00' last_calc_on = sy-datum )
    ).

    " Perform database insertions with table-level acceptance
    MODIFY zemp_dept   FROM TABLE @lt_dept.
    MODIFY zemp_master FROM TABLE @lt_master.
    MODIFY zemp_salary FROM TABLE @lt_salary.

    COMMIT WORK AND WAIT.
    WRITE: / '--- INITIAL TEST DATA SEEDING COMPLETE ---'.
    WRITE: / '4 Departments inserted into ZEMP_DEPT.'.
    WRITE: / '4 Employees inserted into ZEMP_MASTER & ZEMP_SALARY.'.
    WRITE: / 'System is fully primed for testing.'.
  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
*       SELECTION-SCREEN DEFINITION
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_disp RADIOBUTTON GROUP g1 DEFAULT 'X' USER-COMMAND mod,
              p_mnt  RADIOBUTTON GROUP g1,
              p_del  RADIOBUTTON GROUP g1,
              p_seed RADIOBUTTON GROUP g1.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_deptid TYPE zemp_dept-dept_id     MODIF ID m1,
              p_dname  TYPE zemp_dept-dept_name   MODIF ID m2,
              p_cstctr TYPE zemp_dept-cost_center MODIF ID m2,
              p_loc    TYPE zemp_dept-location    MODIF ID m2.
SELECTION-SCREEN END OF BLOCK b2.

*----------------------------------------------------------------------*
*       AT SELECTION-SCREEN OUTPUT
*----------------------------------------------------------------------*
AT SELECTION-SCREEN OUTPUT.
  " Dynamic screen modification to enable/disable fields based on mode
  LOOP AT SCREEN.
    IF p_disp = 'X' OR p_del = 'X'.
      IF screen-group1 = 'M2'.
        screen-input = 0.
        MODIFY SCREEN.
      ENDIF.
    ELSEIF p_seed = 'X'.
      IF screen-group1 = 'M1' OR screen-group1 = 'M2'.
        screen-input = 0.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
  ENDLOOP.

*----------------------------------------------------------------------*
*       AT SELECTION-SCREEN (Validation)
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
  IF ( p_disp = 'X' OR p_mnt = 'X' OR p_del = 'X' ) AND p_deptid IS INITIAL.
    " Mandatory fields are missing. Please complete.
    MESSAGE e012(zemp_msg).
  ENDIF.

  IF p_mnt = 'X' AND ( p_dname IS INITIAL OR p_cstctr IS INITIAL OR p_loc IS INITIAL ).
    " Mandatory fields are missing. Please complete.
    MESSAGE e012(zemp_msg).
  ENDIF.

*----------------------------------------------------------------------*
*       START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.
  " Instantiate the local manager class using modern NEW operator
  DATA(lo_dept_manager) = NEW lcl_dept_manager( ).

  IF p_disp = 'X'.
    lo_dept_manager->display_department( p_deptid ).
  ELSEIF p_mnt = 'X'.
    lo_dept_manager->maintain_department( iv_dept_id = p_deptid
                                          iv_name    = p_dname
                                          iv_costctr = p_cstctr
                                          iv_loc     = p_loc ).
  ELSEIF p_del = 'X'.
    lo_dept_manager->delete_department( p_deptid ).
  ELSEIF p_seed = 'X'.
    lo_dept_manager->seed_initial_data( ).
  ENDIF.
