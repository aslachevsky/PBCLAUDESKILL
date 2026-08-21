$PBExportHeader$u_st.sru
forward
global type u_st from statictext
end type
end forward

global type u_st from statictext
int Width=800
int Height=76
string Text=""
long BackColor=16777215
long TextColor=2696481
string FaceName="Segoe UI"
int TextSize=-10
end type
global u_st u_st

forward prototypes
public subroutine of_set_style (string as_style)
end prototypes

type variables
string is_current_style = "base"
end variables

event constructor;

end event

public subroutine of_set_style (string as_style)

is_current_style = lower(as_style)

end subroutine

