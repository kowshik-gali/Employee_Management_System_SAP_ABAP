# SAP ABAP Project: Employee Management System (EMS)
## Phase 3: Department Management Module & Master Data Setup

**Program Name:** `ZEMP_DEPT_MAINTENANCE`  
**Transaction Code:** `ZEMP_DEPT`  
**Target Release:** SAP NetWeaver 7.5 / SAP S/4HANA  
**Author:** Senior SAP ABAP Consultant  

---

## 1. Module Overview & Technical Architecture

The **Department Management Module** provides an enterprise-grade utility to manage organizational department master data (`ZEMP_DEPT`). In addition to standard CRUD (Create, Read, Update, Delete) operations, this module incorporates an automated **Test Data Seeder** (`P_SEED`). This seeder acts as an initial data loader, populating `ZEMP_DEPT`, `ZEMP_MASTER`, and `ZEMP_SALARY` with realistic corporate records to facilitate rapid testing and verification for all subsequent modules.

### Key Architectural & NW 7.5 Features:
1. **Object-Oriented ABAP:** Business logic is fully encapsulated within a local final class (`LCL_DEPT_MANAGER`).
2. **Dynamic Selection Screen:** Utilizes `AT SELECTION-SCREEN OUTPUT` (`LOOP AT SCREEN`) to dynamically enable/disable input fields depending on the selected execution mode (Display, Maintain, Delete, or Seed Data).
3. **Modern Open SQL Syntax:** Features `@` escaping for host variables, inline table/work area declarations (`DATA(...)`), and the `VALUE #( )` operator for populating internal tables.
4. **Interactive Messaging:** Integrates directly with custom message class `ZEMP_MSG`.

---

## 2. Complete ABAP Source Code (`ZEMP_DEPT_MAINTENANCE`)

```abap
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
```

---

## 3. Line-by-Line Code Explanation

### Header & Program Declaration
* `REPORT zemp_dept_maintenance MESSAGE-ID zemp_msg.`: Declares the executable ABAP program name and binds the custom message class `ZEMP_MSG`, allowing the use of direct message numbers (e.g., `MESSAGE e006`).

### Local Class Definition
* `CLASS lcl_dept_manager DEFINITION FINAL.`: Defines a local class for handling department logic. Marked `FINAL` for performance optimization, indicating it cannot be inherited.
* `PUBLIC SECTION.`: Defines the public visibility scope for the class methods so they can be invoked from `START-OF-SELECTION`.
* `METHODS: display_department IMPORTING iv_dept_id TYPE zde_dept_id,...`: Defines four core business methods with explicit typed importing parameters corresponding to our custom Data Elements (`ZDE_*`).

### Class Implementation: `display_department`
* `SELECT SINGLE dept_id, dept_name, cost_center, location`: Initiates an Open SQL query to fetch exactly one record matching the primary key. Selecting explicit fields rather than `SELECT *` optimizes database network load.
* `FROM zemp_dept`: Indicates the target DDIC table.
* `WHERE dept_id = @iv_dept_id`: Filters the database query. The `@` symbol is mandatory in NW 7.5 syntax to escape host variables (local ABAP variables).
* `INTO @DATA(ls_dept).`: Uses an inline declaration (`DATA(...)`) to dynamically create a local work area `ls_dept` with a structure matching the selected database fields.
* `IF sy-subrc = 0.`: Checks the return code of the SQL statement. `0` indicates success (record found).
* `WRITE: / ...`: Outputs the fetched department details to the basic list screen.
* `MESSAGE e006(zemp_msg) WITH iv_dept_id.`: If `sy-subrc <> 0`, raises an Error message (`e`) using message `006` from `ZEMP_MSG` ("Department &1 does not exist in master table"), passing `iv_dept_id` into placeholder `&1`.

### Class Implementation: `maintain_department`
* `DATA(ls_dept) = VALUE zemp_dept( ... ).`: Uses an inline declaration combined with the modern `VALUE` constructor to populate a work area structured exactly like table `ZEMP_DEPT`.
* `mandt = sy-mandt`: Explicitly sets the client field to the current logon client (`sy-mandt`).
* `MODIFY zemp_dept FROM @ls_dept.`: Executes an Open SQL `MODIFY` statement. In ABAP, `MODIFY` acts as an "upsert": if the primary key (`DEPT_ID`) exists, it updates the record; if it does not exist, it inserts a new record.
* `COMMIT WORK AND WAIT.`: Commits the database logical unit of work (LUW) synchronously, guaranteeing data persistence before continuing.
* `MESSAGE s011(zemp_msg) WITH iv_dept_id.`: Displays a Success message (`s`) in the status bar ("Department &1 successfully saved").
* `ROLLBACK WORK.`: Reverts any pending database changes if `MODIFY` fails (`sy-subrc <> 0`).

### Class Implementation: `delete_department`
* `SELECT SINGLE emp_id FROM zemp_master WHERE dept_id = @iv_dept_id INTO @DATA(lv_emp_id).`: Prior to deleting a department, queries `ZEMP_MASTER` to check if any employee is currently assigned to this `DEPT_ID`.
* `IF sy-subrc = 0. MESSAGE e000(zemp_msg)...`: If an employee is found, throws an immediate error message, terminating execution and protecting database foreign key integrity.
* `DELETE FROM zemp_dept WHERE dept_id = @iv_dept_id.`: Executes Open SQL deletion for the specific department ID.

### Class Implementation: `seed_initial_data`
* `DATA(lt_dept) = VALUE zemp_dept_tab( ( ... ) ( ... ) ).`: Uses the `VALUE` constructor to build and populate an entire internal table (`lt_dept`) in a single statement, containing 4 real-world corporate departments (`IT01`, `HR01`, `FIN1`, `SAL1`).
* `DATA(lt_master) = VALUE zemp_master_tab( ... ).`: Constructs an internal table of 4 sample employees with assorted statuses (`A` and `I`).
* `DATA(lt_salary) = VALUE zemp_salary_tab( ... ).`: Constructs an internal table of corresponding salary figures for the 4 employees.
* `MODIFY zemp_dept FROM TABLE @lt_dept.`: Uses batch Open SQL `MODIFY` to insert/update the internal table records into the database table in a single database call, which is highly optimized compared to looping and inserting one by one.
* `COMMIT WORK AND WAIT.`: Persists all seeded records across the three tables.

### Selection Screen Definition
* `SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.`: Creates a visual bordered frame on the selection screen with a title (defined in Text Symbols).
* `PARAMETERS: p_disp RADIOBUTTON GROUP g1 DEFAULT 'X' USER-COMMAND mod,...`: Defines mutually exclusive radio buttons for the four execution modes. `USER-COMMAND mod` triggers an immediate screen roundtrip (PAI -> PBO) whenever the user clicks a different radio button.
* `PARAMETERS: p_deptid TYPE zemp_dept-dept_id MODIF ID m1,...`: Defines input parameters linked to the exact Data Elements of the database table fields. `MODIF ID` assigns the fields to modification groups (`M1`, `M2`) for dynamic screen handling.

### At Selection-Screen Output (PBO)
* `AT SELECTION-SCREEN OUTPUT.`: Event triggered during Process Before Output (PBO) before the selection screen is rendered.
* `LOOP AT SCREEN.`: Iterates through the internal table `SCREEN` containing properties of all UI elements on the selection screen.
* `IF p_disp = 'X' OR p_del = 'X'. IF screen-group1 = 'M2'. screen-input = 0. MODIFY SCREEN.`: If Display or Delete mode is selected, changes the `input` property of group `M2` (Name, Cost Center, Location) to `0` (disabled/grayed out), since only `DEPT_ID` is required. `MODIFY SCREEN` applies the change.
* `ELSEIF p_seed = 'X'...`: If Seed Data mode is selected, disables all input fields (`M1` and `M2`).

### At Selection-Screen (PAI / Validation)
* `AT SELECTION-SCREEN.`: Event triggered during Process After Input (PAI) when the user clicks Execute (`F8`).
* `IF ( p_disp = 'X' OR p_mnt = 'X' OR p_del = 'X' ) AND p_deptid IS INITIAL. MESSAGE e012(zemp_msg).`: Validates that `DEPT_ID` is not blank for Display, Maintain, or Delete modes. If blank, raises error `012` ("Mandatory fields are missing").
* `IF p_mnt = 'X' AND ( p_dname IS INITIAL...`: Validates that Name, Cost Center, and Location are filled during Maintain mode.

### Start of Selection
* `START-OF-SELECTION.`: Main execution event triggered after all selection screen validations pass.
* `DATA(lo_dept_manager) = NEW lcl_dept_manager( ).`: Instantiates the local class object using the modern `NEW` operator and inline declaration.
* `IF p_disp = 'X'. lo_dept_manager->display_department( p_deptid ). ...`: Invokes the appropriate class method depending on the selected radio button.

---

## 4. Transaction Code Creation (`SE93`)

To make this program accessible to end-users without accessing `SE38`/`SA38`, a transaction code is created.

* **Transaction Code:** `ZEMP_DEPT`
* **Transaction Type:** Program and selection screen (Report transaction)
* **Program:** `ZEMP_DEPT_MAINTENANCE`
* **Selection Screen:** `1000` (Default selection screen generated by `REPORT`)
* **GUI Support:** SAP GUI for Windows, SAP GUI for HTML, SAP GUI for Java.

---
*End of Phase 3 Deliverable. Awaiting stakeholder approval to proceed to Phase 4.*
