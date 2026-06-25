*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINO01
*& Description: Process Before Output (PBO) Modules
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Module STATUS_1000 OUTPUT
*& Description: Sets GUI Status and Titlebar for Initial Screen 1000
*&---------------------------------------------------------------------*
MODULE status_1000 OUTPUT.
  SET PF-STATUS 'ZSTATUS_MAIN'.
  SET TITLEBAR 'TIT_1000'. " Title: Employee Maintenance - Initial Screen
  
  " Initialize default radio button on first load
  IF gv_mode_reg IS INITIAL AND gv_mode_upd IS INITIAL AND gv_mode_del IS INITIAL.
    gv_mode_reg = abap_true.
  ENDIF.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module STATUS_2000 OUTPUT
*& Description: Sets GUI Status and Titlebar for Detail Screen 2000
*&---------------------------------------------------------------------*
MODULE status_2000 OUTPUT.
  SET PF-STATUS 'ZSTATUS_MAIN'.
  
  IF gv_action_mode = 'REG'.
    SET TITLEBAR 'TIT_2000_REG'. " Title: Employee Registration
  ELSEIF gv_action_mode = 'UPD'.
    SET TITLEBAR 'TIT_2000_UPD'. " Title: Update Employee Master Data
  ELSEIF gv_action_mode = 'DEL'.
    SET TITLEBAR 'TIT_2000_DEL'. " Title: Delete Employee Record
  ENDIF.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module MODIFY_SCREEN_2000 OUTPUT
*& Description: Dynamically adjusts screen element attributes
*&---------------------------------------------------------------------*
MODULE modify_screen_2000 OUTPUT.
  LOOP AT SCREEN.
    " Prevent modification of Employee ID on Detail Screen in all modes
    IF screen-name = 'ZEMP_MASTER-EMP_ID'.
      screen-input = 0.
      MODIFY SCREEN.
    ENDIF.

    " In Delete mode, make all fields read-only
    IF gv_action_mode = 'DEL'.
      IF screen-group1 = 'DAT'. " Group 'DAT' assigned to all data input fields
        screen-input = 0.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
  ENDLOOP.
ENDMODULE.
