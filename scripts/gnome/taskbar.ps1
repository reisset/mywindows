# Taskbar state through SHAppBarMessage: it applies live and Explorer saves it,
# so no registry blob to edit and no Explorer restart. Dot-source it.

if (-not ('MyWindows.AppBar' -as [type])) {
    Add-Type -Namespace MyWindows -Name AppBar -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)]
public struct Data {
    public uint cbSize;
    public IntPtr hWnd;
    public uint uCallbackMessage;
    public uint uEdge;
    public int left, top, right, bottom;
    public IntPtr lParam;
}

[DllImport("shell32.dll")]
private static extern UIntPtr SHAppBarMessage(uint message, ref Data data);

private static Data NewData() {
    Data data = new Data();
    data.cbSize = (uint)Marshal.SizeOf(typeof(Data));
    return data;
}

// 4 = ABM_GETSTATE
public static int GetState() {
    Data data = NewData();
    return (int)SHAppBarMessage(4, ref data).ToUInt32();
}

// 0xA = ABM_SETSTATE
public static void SetState(int state) {
    Data data = NewData();
    data.lParam = (IntPtr)state;
    SHAppBarMessage(0xA, ref data);
}
'@
}
