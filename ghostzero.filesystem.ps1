#requires -Version 5.1

if ($null -eq (Get-Variable -Name GhostWorkspaceSessions -Scope Script -ErrorAction SilentlyContinue)) {
    $script:GhostWorkspaceSessions = @{}
}
if ($null -eq (Get-Variable -Name GhostWorkspaceTestSeam -Scope Script -ErrorAction SilentlyContinue)) {
    $script:GhostWorkspaceTestSeam = $null
}
$script:GhostWorkspaceExcludedDirectories = @(
    '.git', 'node_modules', 'vendor', 'bin', 'obj', 'dist', 'build', 'coverage',
    '.next', '.venv', 'venv', '__pycache__', '.ssh', '.aws', '.azure', '.gnupg',
    '.kube', '.docker', '.terraform', '.pulumi', '.firebase'
)
$script:GhostWorkspaceMaxEntries = 200
$script:GhostWorkspaceMaxDepth = 3
$script:GhostWorkspaceMaxFileBytes = 1MB
$script:GhostWorkspaceMaxFileCharacters = 16KB
$script:GhostWorkspaceMaxContextFiles = 20
$script:GhostWorkspaceMaxContextCharacters = 48000
$script:GhostWorkspaceMaxEstimatedInputTokens = 12000
$script:GhostWorkspaceMaxActions = 8
$script:GhostWorkspaceMaxSearchResults = 100
$script:GhostWorkspaceMaxSearchSnippetCharacters = 160

if ($null -eq ('GhostZeroWorkspaceNativePath' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;

public sealed class GhostWorkspaceNativeEntry
{
    public string Name;
    public uint Attributes;
    public ulong FileId;
    public long Length;
}

public sealed class GhostWorkspaceNativeInfo
{
    public uint Attributes;
    public uint VolumeSerialNumber;
    public ulong FileId;
    public uint NumberOfLinks;
    public long Length;
    public long LastWriteTime;
}

public static class GhostZeroWorkspaceNativePath
{
    private const uint FILE_LIST_DIRECTORY = 0x00000001;
    private const uint FILE_READ_DATA = 0x00000001;
    private const uint FILE_WRITE_DATA = 0x00000002;
    private const uint FILE_ADD_FILE = 0x00000002;
    private const uint FILE_DELETE_CHILD = 0x00000040;
    private const uint FILE_READ_ATTRIBUTES = 0x00000080;
    private const uint DELETE = 0x00010000;
    private const uint SYNCHRONIZE = 0x00100000;
    private const uint FILE_SHARE_READ = 0x00000001;
    private const uint FILE_SHARE_WRITE = 0x00000002;
    private const uint FILE_SHARE_DELETE = 0x00000004;
    private const uint OPEN_EXISTING = 3;
    private const uint FILE_FLAG_BACKUP_SEMANTICS = 0x02000000;
    private const uint FILE_FLAG_OPEN_REPARSE_POINT = 0x00200000;
    private const uint FILE_DIRECTORY_FILE = 0x00000001;
    private const uint FILE_NON_DIRECTORY_FILE = 0x00000040;
    private const uint FILE_OPEN_REPARSE_POINT = 0x00200000;
    private const uint FILE_SYNCHRONOUS_IO_NONALERT = 0x00000020;
    private const uint FILE_CREATE = 2;
    private const uint FILE_ATTRIBUTE_NORMAL = 0x00000080;
    private const uint OBJ_CASE_INSENSITIVE = 0x00000040;
    private const int FileIdBothDirectoryInfo = 10;
    private const int FileIdBothDirectoryRestartInfo = 11;
    private const int FileRenameInfo = 10;
    private const int FileDispositionInfo = 4;
    private const int ERROR_NO_MORE_FILES = 18;

    [StructLayout(LayoutKind.Sequential)]
    private struct ByHandleFileInformation
    {
        public uint FileAttributes;
        public System.Runtime.InteropServices.ComTypes.FILETIME CreationTime;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastAccessTime;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWriteTime;
        public uint VolumeSerialNumber;
        public uint FileSizeHigh;
        public uint FileSizeLow;
        public uint NumberOfLinks;
        public uint FileIndexHigh;
        public uint FileIndexLow;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct FileIdBothDirectoryInfoHeader
    {
        public uint NextEntryOffset;
        public uint FileIndex;
        public long CreationTime;
        public long LastAccessTime;
        public long LastWriteTime;
        public long ChangeTime;
        public long EndOfFile;
        public long AllocationSize;
        public uint FileAttributes;
        public uint FileNameLength;
        public uint EaSize;
        public byte ShortNameLength;
        public byte Reserved;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 12)]
        public string ShortName;
        public long FileId;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct UnicodeString
    {
        public ushort Length;
        public ushort MaximumLength;
        public IntPtr Buffer;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct ObjectAttributes
    {
        public int Length;
        public IntPtr RootDirectory;
        public IntPtr ObjectName;
        public uint Attributes;
        public IntPtr SecurityDescriptor;
        public IntPtr SecurityQualityOfService;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct IoStatusBlock
    {
        public IntPtr Status;
        public IntPtr Information;
    }

    [DllImport("kernel32.dll", EntryPoint = "CreateFileW", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern SafeFileHandle CreateFile(
        string fileName,
        uint desiredAccess,
        uint shareMode,
        IntPtr securityAttributes,
        uint creationDisposition,
        uint flagsAndAttributes,
        IntPtr templateFile);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern bool GetVolumeInformationW(
        string rootPathName,
        StringBuilder volumeNameBuffer,
        uint volumeNameSize,
        IntPtr volumeSerialNumber,
        IntPtr maximumComponentLength,
        IntPtr fileSystemFlags,
        StringBuilder fileSystemNameBuffer,
        uint fileSystemNameSize);

    [DllImport("kernel32.dll", EntryPoint = "GetDriveTypeW", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern uint GetDriveType(string rootPathName);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetFileInformationByHandle(
        SafeFileHandle hFile,
        out ByHandleFileInformation fileInformation);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetFileInformationByHandleEx(
        SafeFileHandle hFile,
        int fileInformationClass,
        IntPtr fileInformation,
        uint bufferSize);

    [DllImport("ntdll.dll")]
    private static extern int NtOpenFile(
        out IntPtr fileHandle,
        uint desiredAccess,
        ref ObjectAttributes objectAttributes,
        out IoStatusBlock ioStatusBlock,
        uint shareAccess,
        uint openOptions);

    [DllImport("ntdll.dll")]
    private static extern int NtCreateFile(
        out IntPtr fileHandle,
        uint desiredAccess,
        ref ObjectAttributes objectAttributes,
        out IoStatusBlock ioStatusBlock,
        IntPtr allocationSize,
        uint fileAttributes,
        uint shareAccess,
        uint createDisposition,
        uint createOptions,
        IntPtr eaBuffer,
        uint eaLength);

    [DllImport("ntdll.dll")]
    private static extern int NtSetInformationFile(
        SafeFileHandle hFile,
        out IoStatusBlock ioStatusBlock,
        IntPtr fileInformation,
        uint length,
        int fileInformationClass);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool SetFileInformationByHandle(
        SafeFileHandle hFile,
        int fileInformationClass,
        IntPtr fileInformation,
        uint bufferSize);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool FlushFileBuffers(SafeFileHandle hFile);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool ReadFile(
        SafeFileHandle hFile,
        byte[] buffer,
        uint bytesToRead,
        out uint bytesRead,
        IntPtr overlapped);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool WriteFile(
        SafeFileHandle hFile,
        byte[] buffer,
        uint bytesToWrite,
        out uint bytesWritten,
        IntPtr overlapped);

    public static string GetFileSystemName(string volumeRoot)
    {
        StringBuilder fileSystemName = new StringBuilder(64);
        if (!GetVolumeInformationW(volumeRoot, null, 0, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, fileSystemName, (uint)fileSystemName.Capacity))
        {
            throw new IOException("The workspace volume could not be verified.");
        }
        return fileSystemName.ToString();
    }

    public static bool IsFixedLocalDrive(string volumeRoot)
    {
        return GetDriveType(volumeRoot) == 3;
    }

    public static SafeFileHandle OpenVolumeRoot(string path)
    {
        SafeFileHandle handle = CreateFile(
            path,
            FILE_LIST_DIRECTORY | FILE_READ_ATTRIBUTES | SYNCHRONIZE,
            FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
            IntPtr.Zero,
            OPEN_EXISTING,
            FILE_FLAG_BACKUP_SEMANTICS | FILE_FLAG_OPEN_REPARSE_POINT,
            IntPtr.Zero);
        if (handle == null || handle.IsInvalid)
        {
            if (handle != null) handle.Dispose();
            throw new IOException("The workspace volume root could not be opened safely.");
        }
        return handle;
    }

    public static SafeFileHandle OpenRelative(
        SafeFileHandle parent,
        string name,
        bool directory)
    {
        return OpenRelativeCore(parent, name, directory ? 1 : 2);
    }

    public static SafeFileHandle OpenRelativeAny(SafeFileHandle parent, string name)
    {
        return OpenRelativeCore(parent, name, 0);
    }

    public static SafeFileHandle TryOpenRelativeAny(SafeFileHandle parent, string name)
    {
        return OpenRelativeCore(parent, name, 2, true);
    }

    public static SafeFileHandle OpenRelativeDirectoryForEdit(SafeFileHandle parent, string name)
    {
        return OpenRelativeCore(
            parent,
            name,
            1,
            false,
            FILE_LIST_DIRECTORY | FILE_ADD_FILE | FILE_DELETE_CHILD | DELETE | FILE_READ_ATTRIBUTES | SYNCHRONIZE,
            FILE_SHARE_READ | FILE_SHARE_WRITE);
    }

    public static SafeFileHandle OpenRelativeForDelete(SafeFileHandle parent, string name)
    {
        return OpenRelativeCore(
            parent,
            name,
            2,
            false,
            DELETE | FILE_READ_ATTRIBUTES | SYNCHRONIZE,
            FILE_SHARE_READ | FILE_SHARE_WRITE);
    }

    private static SafeFileHandle OpenRelativeCore(
        SafeFileHandle parent,
        string name,
        int kind,
        bool returnIfNotFound = false,
        uint accessOverride = 0,
        uint shareOverride = FILE_SHARE_READ | FILE_SHARE_WRITE)
    {
        if (parent == null || parent.IsInvalid || parent.IsClosed ||
            String.IsNullOrEmpty(name) || name == "." || name == ".." ||
            name.IndexOf('\\') >= 0 || name.IndexOf('/') >= 0 || name.IndexOf(':') >= 0)
        {
            throw new IOException("The workspace child name or parent handle is invalid.");
        }

        IntPtr nameBuffer = IntPtr.Zero;
        IntPtr unicodeStringPointer = IntPtr.Zero;
        IntPtr fileHandle = IntPtr.Zero;
        bool parentReferenceAdded = false;
        try
        {
            int byteLength = checked(name.Length * 2);
            nameBuffer = Marshal.StringToHGlobalUni(name);
            UnicodeString unicodeName = new UnicodeString();
            unicodeName.Length = checked((ushort)byteLength);
            unicodeName.MaximumLength = checked((ushort)(byteLength + 2));
            unicodeName.Buffer = nameBuffer;
            unicodeStringPointer = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(UnicodeString)));
            Marshal.StructureToPtr(unicodeName, unicodeStringPointer, false);

            ObjectAttributes attributes = new ObjectAttributes();
            attributes.Length = Marshal.SizeOf(typeof(ObjectAttributes));
            parent.DangerousAddRef(ref parentReferenceAdded);
            attributes.RootDirectory = parent.DangerousGetHandle();
            attributes.ObjectName = unicodeStringPointer;
            attributes.Attributes = OBJ_CASE_INSENSITIVE;

            IoStatusBlock statusBlock;
            uint access = accessOverride == 0 ? FILE_READ_ATTRIBUTES | SYNCHRONIZE : accessOverride;
            if (accessOverride == 0 && kind == 1) access |= FILE_LIST_DIRECTORY;
            else if (accessOverride == 0 && kind == 2) access |= FILE_READ_DATA;
            uint options = FILE_OPEN_REPARSE_POINT | FILE_SYNCHRONOUS_IO_NONALERT |
                (kind == 1 ? FILE_DIRECTORY_FILE : (kind == 2 ? FILE_NON_DIRECTORY_FILE : 0));
            int status = NtOpenFile(
                out fileHandle,
                access,
                ref attributes,
                out statusBlock,
                shareOverride,
                options);
            if (status < 0 || fileHandle == IntPtr.Zero || fileHandle == new IntPtr(-1))
            {
                if (returnIfNotFound && (status == unchecked((int)0xC0000034) || status == unchecked((int)0xC000003A)))
                {
                    if (fileHandle != IntPtr.Zero && fileHandle != new IntPtr(-1)) CloseHandle(fileHandle);
                    return null;
                }
                if (fileHandle != IntPtr.Zero && fileHandle != new IntPtr(-1))
                {
                    CloseHandle(fileHandle);
                }
                throw new IOException("A workspace child could not be opened relative to its verified parent (native status " + status.ToString("X8") + ").");
            }
            return new SafeFileHandle(fileHandle, true);
        }
        catch (OverflowException)
        {
            throw new IOException("The workspace child name is invalid.");
        }
        finally
        {
            if (parentReferenceAdded) parent.DangerousRelease();
            if (unicodeStringPointer != IntPtr.Zero) Marshal.FreeHGlobal(unicodeStringPointer);
            if (nameBuffer != IntPtr.Zero) Marshal.FreeHGlobal(nameBuffer);
        }
    }

    public static SafeFileHandle CreateStagedFile(SafeFileHandle parent, string name)
    {
        if (parent == null || parent.IsInvalid || parent.IsClosed ||
            String.IsNullOrEmpty(name) || name == "." || name == ".." ||
            name.IndexOf('\\') >= 0 || name.IndexOf('/') >= 0 || name.IndexOf(':') >= 0)
        {
            throw new IOException("The workspace staging name or parent handle is invalid.");
        }

        IntPtr nameBuffer = IntPtr.Zero;
        IntPtr unicodeStringPointer = IntPtr.Zero;
        IntPtr fileHandle = IntPtr.Zero;
        bool parentReferenceAdded = false;
        try
        {
            int byteLength = checked(name.Length * 2);
            nameBuffer = Marshal.StringToHGlobalUni(name);
            UnicodeString unicodeName = new UnicodeString();
            unicodeName.Length = checked((ushort)byteLength);
            unicodeName.MaximumLength = checked((ushort)(byteLength + 2));
            unicodeName.Buffer = nameBuffer;
            unicodeStringPointer = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(UnicodeString)));
            Marshal.StructureToPtr(unicodeName, unicodeStringPointer, false);

            ObjectAttributes attributes = new ObjectAttributes();
            attributes.Length = Marshal.SizeOf(typeof(ObjectAttributes));
            parent.DangerousAddRef(ref parentReferenceAdded);
            attributes.RootDirectory = parent.DangerousGetHandle();
            attributes.ObjectName = unicodeStringPointer;
            attributes.Attributes = OBJ_CASE_INSENSITIVE;

            IoStatusBlock statusBlock;
            int status = NtCreateFile(
                out fileHandle,
                FILE_WRITE_DATA | FILE_READ_ATTRIBUTES | DELETE | SYNCHRONIZE,
                ref attributes,
                out statusBlock,
                IntPtr.Zero,
                FILE_ATTRIBUTE_NORMAL,
                FILE_SHARE_READ,
                FILE_CREATE,
                FILE_NON_DIRECTORY_FILE | FILE_OPEN_REPARSE_POINT | FILE_SYNCHRONOUS_IO_NONALERT,
                IntPtr.Zero,
                0);
            if (status < 0 || fileHandle == IntPtr.Zero || fileHandle == new IntPtr(-1))
            {
                if (fileHandle != IntPtr.Zero && fileHandle != new IntPtr(-1)) CloseHandle(fileHandle);
                throw new IOException("A staging file could not be created relative to its verified workspace directory.");
            }
            return new SafeFileHandle(fileHandle, true);
        }
        catch (OverflowException)
        {
            throw new IOException("The workspace staging name is invalid.");
        }
        finally
        {
            if (parentReferenceAdded) parent.DangerousRelease();
            if (unicodeStringPointer != IntPtr.Zero) Marshal.FreeHGlobal(unicodeStringPointer);
            if (nameBuffer != IntPtr.Zero) Marshal.FreeHGlobal(nameBuffer);
        }
    }

    public static void WriteStagedFile(SafeFileHandle handle, byte[] bytes)
    {
        if (handle == null || handle.IsInvalid || handle.IsClosed || bytes == null)
        {
            throw new IOException("The staged workspace file is invalid.");
        }
        int offset = 0;
        while (offset < bytes.Length)
        {
            int count = Math.Min(65536, bytes.Length - offset);
            byte[] chunk = new byte[count];
            Buffer.BlockCopy(bytes, offset, chunk, 0, count);
            uint written;
            if (!WriteFile(handle, chunk, (uint)count, out written, IntPtr.Zero) || written == 0)
            {
                throw new IOException("The staged workspace file could not be written completely.");
            }
            offset += checked((int)written);
        }
        if (!FlushFileBuffers(handle))
        {
            throw new IOException("The staged workspace file could not be flushed safely.");
        }
    }

    public static void RenameRelative(SafeFileHandle file, SafeFileHandle parent, string name, bool replace)
    {
        if (file == null || file.IsInvalid || file.IsClosed ||
            parent == null || parent.IsInvalid || parent.IsClosed ||
            String.IsNullOrEmpty(name) || name == "." || name == ".." ||
            name.IndexOf('\\') >= 0 || name.IndexOf('/') >= 0 || name.IndexOf(':') >= 0)
        {
            throw new IOException("The workspace replacement target or handle is invalid.");
        }

        byte[] nameBytes = Encoding.Unicode.GetBytes(name);
        int rootOffset = IntPtr.Size == 8 ? 8 : 4;
        int nameLengthOffset = checked(rootOffset + IntPtr.Size);
        int nameOffset = checked(nameLengthOffset + sizeof(uint));
        int bufferLength = checked(nameOffset + nameBytes.Length + (IntPtr.Size == 8 ? 4 : 0));
        IntPtr buffer = Marshal.AllocHGlobal(bufferLength);
        bool parentReferenceAdded = false;
        try
        {
            for (int index = 0; index < bufferLength; index++) Marshal.WriteByte(buffer, index, 0);
            Marshal.WriteByte(buffer, 0, replace ? (byte)1 : (byte)0);
            parent.DangerousAddRef(ref parentReferenceAdded);
            Marshal.WriteIntPtr(buffer, rootOffset, parent.DangerousGetHandle());
            Marshal.WriteInt32(buffer, nameLengthOffset, nameBytes.Length);
            Marshal.Copy(nameBytes, 0, IntPtr.Add(buffer, nameOffset), nameBytes.Length);
            IoStatusBlock statusBlock;
            int status = NtSetInformationFile(file, out statusBlock, buffer, (uint)bufferLength, FileRenameInfo);
            if (status < 0)
            {
                throw new IOException("The staged workspace file could not be atomically installed (native status " + status.ToString("X8") + ").");
            }
        }
        finally
        {
            if (parentReferenceAdded) parent.DangerousRelease();
            Marshal.FreeHGlobal(buffer);
        }
    }

    public static void DeleteFileByHandle(SafeFileHandle file)
    {
        if (file == null || file.IsInvalid || file.IsClosed) return;
        IntPtr buffer = Marshal.AllocHGlobal(1);
        try
        {
            Marshal.WriteByte(buffer, 0, 1);
            if (!SetFileInformationByHandle(file, FileDispositionInfo, buffer, 1))
            {
                throw new IOException("A workspace staging file could not be removed safely.");
            }
        }
        finally
        {
            Marshal.FreeHGlobal(buffer);
        }
    }

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool CloseHandle(IntPtr handle);

    public static GhostWorkspaceNativeInfo GetHandleInfo(SafeFileHandle handle)
    {
        ByHandleFileInformation nativeInfo;
        if (handle == null || handle.IsInvalid || handle.IsClosed ||
            !GetFileInformationByHandle(handle, out nativeInfo))
        {
            throw new IOException("Workspace object identity could not be verified.");
        }

        GhostWorkspaceNativeInfo info = new GhostWorkspaceNativeInfo();
        info.Attributes = nativeInfo.FileAttributes;
        info.VolumeSerialNumber = nativeInfo.VolumeSerialNumber;
        info.FileId = ((ulong)nativeInfo.FileIndexHigh << 32) | nativeInfo.FileIndexLow;
        info.NumberOfLinks = nativeInfo.NumberOfLinks;
        info.Length = ((long)nativeInfo.FileSizeHigh << 32) | nativeInfo.FileSizeLow;
        info.LastWriteTime = ((long)(uint)nativeInfo.LastWriteTime.dwHighDateTime << 32) |
            (uint)nativeInfo.LastWriteTime.dwLowDateTime;
        return info;
    }

    public static GhostWorkspaceNativeEntry[] EnumerateDirectoryBatch(SafeFileHandle directory, bool restart)
    {
        const int bufferLength = 65536;
        IntPtr buffer = Marshal.AllocHGlobal(bufferLength);
        try
        {
            bool success = GetFileInformationByHandleEx(
                directory,
                restart ? FileIdBothDirectoryRestartInfo : FileIdBothDirectoryInfo,
                buffer,
                (uint)bufferLength);
            if (!success)
            {
                int error = Marshal.GetLastWin32Error();
                if (error == ERROR_NO_MORE_FILES) return new GhostWorkspaceNativeEntry[0];
                throw new IOException("The workspace directory could not be enumerated by handle.");
            }

            int fileNameLengthOffset = Marshal.OffsetOf(typeof(FileIdBothDirectoryInfoHeader), "FileNameLength").ToInt32();
            int fileIdOffset = Marshal.OffsetOf(typeof(FileIdBothDirectoryInfoHeader), "FileId").ToInt32();
            int fileNameOffset = fileIdOffset + sizeof(long);
            List<GhostWorkspaceNativeEntry> entries = new List<GhostWorkspaceNativeEntry>();
            int offset = 0;
            while (true)
            {
                if (offset < 0 || offset + fileNameOffset > bufferLength)
                {
                    throw new IOException("The native directory response was malformed.");
                }

                IntPtr current = IntPtr.Add(buffer, offset);
                FileIdBothDirectoryInfoHeader header = (FileIdBothDirectoryInfoHeader)Marshal.PtrToStructure(
                    current,
                    typeof(FileIdBothDirectoryInfoHeader));
                if ((header.FileNameLength & 1) != 0 ||
                    header.FileNameLength > bufferLength - offset - fileNameOffset)
                {
                    throw new IOException("The native directory response was malformed.");
                }
                string name = Marshal.PtrToStringUni(
                    IntPtr.Add(current, fileNameOffset),
                    checked((int)(header.FileNameLength / 2)));
                GhostWorkspaceNativeEntry entry = new GhostWorkspaceNativeEntry();
                entry.Name = name;
                entry.Attributes = header.FileAttributes;
                entry.FileId = unchecked((ulong)header.FileId);
                entry.Length = header.EndOfFile;
                entries.Add(entry);

                if (header.NextEntryOffset == 0) break;
                if (header.NextEntryOffset < fileNameOffset ||
                    header.NextEntryOffset > bufferLength - offset)
                {
                    throw new IOException("The native directory response was malformed.");
                }
                offset += checked((int)header.NextEntryOffset);
            }
            return entries.ToArray();
        }
        catch (OverflowException)
        {
            throw new IOException("The native directory response was malformed.");
        }
        finally
        {
            Marshal.FreeHGlobal(buffer);
        }
    }

    public static byte[] ReadFileBounded(SafeFileHandle handle, int maximumBytes)
    {
        if (maximumBytes < 0) throw new IOException("The file size limit is invalid.");
        using (MemoryStream memory = new MemoryStream())
        {
            byte[] buffer = new byte[8192];
            while (true)
            {
                uint bytesRead;
                if (!ReadFile(handle, buffer, (uint)buffer.Length, out bytesRead, IntPtr.Zero))
                {
                    throw new IOException("The workspace file could not be read safely.");
                }
                if (bytesRead == 0) break;
                if (memory.Length + bytesRead > maximumBytes)
                {
                    throw new InvalidDataException("The file exceeds the 1 MiB inspection limit.");
                }
                memory.Write(buffer, 0, (int)bytesRead);
            }
            return memory.ToArray();
        }
    }

    public static uint GetHardLinkCount(SafeFileHandle hFile)
    {
        return GetHandleInfo(hFile).NumberOfLinks;
    }
}
'@ -Language CSharp -ErrorAction Stop
}

function Get-GhostWorkspaceCanonicalPath {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw 'A workspace path is required.'
    }

    try {
        $canonical = [System.IO.Path]::GetFullPath($Path)
    }
    catch {
        throw 'The workspace path is invalid.'
    }

    if ($canonical.StartsWith('\\?\', [System.StringComparison]::OrdinalIgnoreCase) -or
        $canonical.StartsWith('\\.\', [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'Device namespace paths are not supported for workspaces.'
    }

    $pathRoot = [System.IO.Path]::GetPathRoot($canonical)
    if ([string]::Equals($canonical.TrimEnd('\'), $pathRoot.TrimEnd('\'), [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'Select a project directory below the drive or share root.'
    }

    if ($canonical.Length -gt $pathRoot.Length) {
        $canonical = $canonical.TrimEnd('\')
    }
    return $canonical
}

function Test-GhostWorkspaceExcludedDirectory {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$RelativePath)

    $normalized = $RelativePath.Replace('/', '\')
    foreach ($part in ($normalized -split '\\')) {
        if ([string]::IsNullOrEmpty($part) -or $part -ceq '.') { continue }
        foreach ($excluded in $script:GhostWorkspaceExcludedDirectories) {
            if ([string]::Equals($part, $excluded, [System.StringComparison]::OrdinalIgnoreCase)) {
                return $true
            }
        }
    }
    return $false
}

function Test-GhostWorkspaceSensitiveFileName {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$RelativePath)

    $normalized = $RelativePath.Replace('/', '\')
    $name = [System.IO.Path]::GetFileName($normalized)
    if ($name -match '(?i)^\.env(?:\.|$)' -or
        $name -match '(?i)^\.?id_(?:rsa|dsa|ecdsa|ed25519)(?:\.|$)' -or
        $name -match '(?i)(?:private.*key|key.*private)' -or
        $name -match '(?i)(?:credential|secret|token|password|passwd)' -or
        $name -match '(?i)\.(?:pem|key|p12|pfx|ppk|jks|keystore|asc)$' -or
        $name -match '(?i)^(?:\.npmrc|\.pypirc|\.netrc|_netrc|nuget\.config|settings\.xml|credentials\.xml)$' -or
        $name -match '(?i)\.tfstate(?:\.|$)') {
        return $true
    }
    return $false
}

function Get-GhostWorkspaceRegistryEntry {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Workspace)

    if ($null -eq $Workspace -or $null -eq $Workspace.PSObject.Properties['WorkspaceId']) {
        throw 'A selected workspace context is required.'
    }
    $id = [string]$Workspace.WorkspaceId
    if ([string]::IsNullOrWhiteSpace($id) -or -not $script:GhostWorkspaceSessions.ContainsKey($id)) {
        throw 'The workspace context is not active. Select the workspace again.'
    }
    $entry = $script:GhostWorkspaceSessions[$id]
    if (-not [object]::ReferenceEquals($Workspace, $entry.Context) -or $Workspace.RootPath -cne $entry.RootPath) {
        throw 'The workspace context changed after selection. Select the workspace again.'
    }
    if ($null -eq $entry.RootHandle -or $entry.RootHandle.IsInvalid -or $entry.RootHandle.IsClosed) {
        throw 'The selected workspace handle is no longer available. Select the workspace again.'
    }
    return $entry
}

function Assert-GhostWorkspaceRoot {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$WorkspaceEntry)

    try {
        $info = [GhostZeroWorkspaceNativePath]::GetHandleInfo($WorkspaceEntry.RootHandle)
        if ($info.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber -or
            $info.FileId -ne $WorkspaceEntry.RootFileId -or
            ($info.Attributes -band [System.IO.FileAttributes]::Directory) -eq 0 -or
            ($info.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'Changed root identity'
        }
    }
    catch {
        throw 'The selected workspace identity could not be verified safely.'
    }
}

function Open-GhostWorkspaceSelectedRoot {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$CanonicalRoot)

    $volumeRoot = [System.IO.Path]::GetPathRoot($CanonicalRoot)
    if ($volumeRoot -notmatch '^[A-Za-z]:\\$') {
        throw 'Only local drive workspaces are supported by the handle-based adapter.'
    }
    if (-not [GhostZeroWorkspaceNativePath]::IsFixedLocalDrive($volumeRoot)) {
        throw 'Only local fixed NTFS volumes are supported by the handle-based adapter.'
    }

    $fileSystemName = [GhostZeroWorkspaceNativePath]::GetFileSystemName($volumeRoot)
    if (-not [string]::Equals($fileSystemName, 'NTFS', [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'The selected workspace volume is unsupported. Use a qualified local NTFS volume.'
    }

    $volumePath = '\\?\' + $volumeRoot
    $volumeHandle = [GhostZeroWorkspaceNativePath]::OpenVolumeRoot($volumePath)
    $currentHandle = $volumeHandle
    $ownsCurrentHandle = $false
    try {
        $volumeInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($volumeHandle)
        if (($volumeInfo.Attributes -band [System.IO.FileAttributes]::Directory) -eq 0 -or
            ($volumeInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'The workspace volume root is not a safe directory.'
        }

        $relativeRoot = $CanonicalRoot.Substring($volumeRoot.Length).Trim('\')
        $components = @($relativeRoot -split '\\' | Where-Object { -not [string]::IsNullOrEmpty($_) })
        if ($components.Count -eq 0) {
            throw 'Select a project directory below the drive root.'
        }
        foreach ($component in $components) {
            $probeHandle = [GhostZeroWorkspaceNativePath]::OpenRelativeAny($currentHandle, $component)
            try {
                $probeInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($probeHandle)
                if ($probeInfo.VolumeSerialNumber -ne $volumeInfo.VolumeSerialNumber -or
                    ($probeInfo.Attributes -band [System.IO.FileAttributes]::Directory) -eq 0 -or
                    ($probeInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw 'A selected workspace path component is not a safe local directory.'
                }
            }
            catch {
                $probeHandle.Dispose()
                throw
            }
            $probeHandle.Dispose()

            $canEdit = $false
            if ($component -ceq $components[-1]) {
                try {
                    $childHandle = [GhostZeroWorkspaceNativePath]::OpenRelativeDirectoryForEdit($currentHandle, $component)
                    $canEdit = $true
                }
                catch {
                    $childHandle = [GhostZeroWorkspaceNativePath]::OpenRelative($currentHandle, $component, $true)
                }
            }
            else {
                $childHandle = [GhostZeroWorkspaceNativePath]::OpenRelative($currentHandle, $component, $true)
            }
            try {
                $childInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($childHandle)
                if ($childInfo.FileId -ne $probeInfo.FileId -or
                    $childInfo.VolumeSerialNumber -ne $probeInfo.VolumeSerialNumber -or
                    ($childInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw 'A selected workspace path component changed identity during opening.'
                }
            }
            catch {
                $childHandle.Dispose()
                throw
            }

            if ($ownsCurrentHandle) { $currentHandle.Dispose() }
            $currentHandle = $childHandle
            $ownsCurrentHandle = $true
        }

        $rootInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($currentHandle)
        $rootHandle = $currentHandle
        $currentHandle = $null
        $ownsCurrentHandle = $false
        return [pscustomobject]@{
            Handle = $rootHandle
            VolumeSerialNumber = $rootInfo.VolumeSerialNumber
            FileId = $rootInfo.FileId
            CanEdit = $canEdit
        }
    }
    catch {
        throw 'The selected workspace could not be opened safely on a qualified local NTFS volume.'
    }
    finally {
        if ($ownsCurrentHandle -and $null -ne $currentHandle) { $currentHandle.Dispose() }
        if ($null -ne $volumeHandle) { $volumeHandle.Dispose() }
    }
}

function New-GhostWorkspaceContext {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Path)

    if ($script:GhostWorkspaceSessions.Count -gt 0) {
        throw 'A task already has an active workspace. Close it before selecting a workspace for another task.'
    }
    $rootPath = Get-GhostWorkspaceCanonicalPath -Path $Path
    $pinnedRoot = Open-GhostWorkspaceSelectedRoot -CanonicalRoot $rootPath
    try {
        $id = [Guid]::NewGuid().ToString('N')
        $context = [pscustomobject]@{
            WorkspaceId = $id
            RootPath = $rootPath
            SelectedAtUtc = [DateTime]::UtcNow
        }
        $script:GhostWorkspaceSessions[$id] = [pscustomobject]@{
            WorkspaceId = $id
            RootPath = $rootPath
            RootHandle = $pinnedRoot.Handle
            RootCanEdit = $pinnedRoot.CanEdit
            RootVolumeSerialNumber = $pinnedRoot.VolumeSerialNumber
            RootFileId = $pinnedRoot.FileId
            Context = $context
            ContextFiles = @{}
            ContextCharacters = 0
            Actions = 0
        }
    }
    catch {
        $pinnedRoot.Handle.Dispose()
        throw
    }

    Invoke-GhostWorkspaceTestSeam -Stage 'AfterWorkspaceSelected' -Data ([pscustomobject]@{
        Workspace = $context
        RootHandle = $pinnedRoot.Handle
    })
    Write-Host "Workspace selected: $rootPath"
    return $context
}

function Select-GhostWorkspace {
    [CmdletBinding()]
    param()

    $path = Read-Host 'Project directory to use as this task workspace'
    if ([string]::IsNullOrWhiteSpace($path)) {
        throw 'Workspace selection was cancelled; no filesystem access was performed.'
    }
    return New-GhostWorkspaceContext -Path $path
}

function Close-GhostWorkspaceContext {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Workspace)

    $entry = Get-GhostWorkspaceRegistryEntry -Workspace $Workspace
    $script:GhostWorkspaceSessions.Remove($entry.WorkspaceId)
    $entry.RootHandle.Dispose()
}

function Resolve-GhostWorkspaceRequestPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [Parameter(Mandatory = $true)][string]$RelativePath
    )

    $entry = Get-GhostWorkspaceRegistryEntry -Workspace $Workspace
    Assert-GhostWorkspaceRoot -WorkspaceEntry $entry
    if ([string]::IsNullOrWhiteSpace($RelativePath)) {
        throw 'A workspace-relative path is required.'
    }

    $relative = $RelativePath.Replace('/', '\')
    if ([System.IO.Path]::IsPathRooted($relative) -or
        $relative.StartsWith('\') -or
        $relative.Contains(':')) {
        throw 'Only relative paths inside the selected workspace are allowed.'
    }

    $segments = New-Object 'System.Collections.Generic.List[string]'
    foreach ($segment in ($relative -split '\\')) {
        if ([string]::IsNullOrEmpty($segment) -or $segment -ceq '.') { continue }
        if ($segment -ceq '..') {
            throw 'Parent-directory traversal is not allowed.'
        }
        if ($segment.EndsWith('.') -or $segment.EndsWith(' ')) {
            throw 'The requested path contains an ambiguous Windows path component.'
        }
        if ($segment -match '(?i)^(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)') {
            throw 'Reserved Windows device names are not valid workspace paths.'
        }
        $segments.Add($segment)
    }

    $relativeCanonical = if ($segments.Count -eq 0) { '.' } else { $segments -join '\' }
    $depth = if ($relativeCanonical -ceq '.') { 0 } else { @($relativeCanonical -split '\\').Count }
    if ($depth -gt ($script:GhostWorkspaceMaxDepth + 1)) {
        throw "Workspace inspection is limited to directory depth $($script:GhostWorkspaceMaxDepth). Narrow the inspection path."
    }
    if (Test-GhostWorkspaceExcludedDirectory -RelativePath $relativeCanonical) {
        throw 'The requested path is inside an excluded directory.'
    }
    if (Test-GhostWorkspaceSensitiveFileName -RelativePath $relativeCanonical) {
        throw 'The requested file is excluded because it may contain credentials or a private key.'
    }

    return [pscustomobject]@{
        Entry = $entry
        RelativePath = $relativeCanonical
        Depth = $depth
        Segments = $segments.ToArray()
    }
}

function Assert-GhostWorkspacePathForAccess {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [switch]$ExcludeLeaf
    )

    return Resolve-GhostWorkspaceRequestPath -Workspace $Workspace -RelativePath $RelativePath
}

function Invoke-GhostWorkspaceTestSeam {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Stage,
        [Parameter(Mandatory = $true)][object]$Data
    )

    if ($script:GhostWorkspaceTestSeam -is [scriptblock]) {
        & $script:GhostWorkspaceTestSeam $Stage $Data | Out-Null
    }
}

function Open-GhostWorkspaceChildHandle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][Microsoft.Win32.SafeHandles.SafeFileHandle]$ParentHandle,
        [Parameter(Mandatory = $true)][string]$Name,
        [bool]$Directory = $false,
        [switch]$AnyType,
        [object]$ExpectedFileId
    )

    $handle = $null
    try {
        if ($AnyType) {
            $handle = [GhostZeroWorkspaceNativePath]::OpenRelativeAny($ParentHandle, $Name)
        }
        else {
            $handle = [GhostZeroWorkspaceNativePath]::OpenRelative($ParentHandle, $Name, $Directory)
        }
        $info = [GhostZeroWorkspaceNativePath]::GetHandleInfo($handle)
        if ($info.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber) {
            throw [System.IO.IOException]::new('The opened object is not on the selected workspace volume.')
        }
        if (($info.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw [System.IO.InvalidDataException]::new('Workspace access through a symbolic link, junction, or reparse point is not allowed.')
        }
        $isDirectory = ($info.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0
        if (-not $AnyType -and $isDirectory -ne $Directory) {
            throw [System.IO.IOException]::new('A workspace entry changed type during access.')
        }
        if ($null -ne $ExpectedFileId -and [UInt64]$ExpectedFileId -ne $info.FileId) {
            throw [System.IO.IOException]::new('A workspace entry changed identity during access.')
        }
        return [pscustomobject]@{
            Handle = $handle
            Info = $info
        }
    }
    catch {
        if ($null -ne $handle) { $handle.Dispose() }
        throw
    }
}

function Open-GhostWorkspaceDirectoryHandle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][string[]]$Segments
    )

    $currentHandle = $WorkspaceEntry.RootHandle
    $ownsCurrentHandle = $false
    try {
        foreach ($segment in $Segments) {
            $child = Open-GhostWorkspaceDirectoryChildHandle -WorkspaceEntry $WorkspaceEntry -ParentHandle $currentHandle -Name $segment
            if ($ownsCurrentHandle) { $currentHandle.Dispose() }
            $currentHandle = $child.Handle
            $ownsCurrentHandle = $true
        }
        return [pscustomobject]@{
            Handle = $currentHandle
            OwnsHandle = $ownsCurrentHandle
        }
    }
    catch {
        if ($ownsCurrentHandle -and $null -ne $currentHandle) { $currentHandle.Dispose() }
        throw
    }
}

function Open-GhostWorkspaceDirectoryChildHandle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][Microsoft.Win32.SafeHandles.SafeFileHandle]$ParentHandle,
        [Parameter(Mandatory = $true)][string]$Name,
        [object]$ExpectedFileId
    )

    $probe = $null
    try {
        $probe = [GhostZeroWorkspaceNativePath]::OpenRelativeAny($ParentHandle, $Name)
        $probeInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($probe)
        if ($probeInfo.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber -or
            ($probeInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw [System.IO.InvalidDataException]::new('Workspace access through a symbolic link, junction, or reparse point is not allowed.')
        }
        if (($probeInfo.Attributes -band [System.IO.FileAttributes]::Directory) -eq 0) {
            throw [System.IO.IOException]::new('A workspace path component is not a directory.')
        }
        if ($null -ne $ExpectedFileId -and [UInt64]$ExpectedFileId -ne $probeInfo.FileId) {
            throw [System.IO.IOException]::new('A workspace directory changed identity during access.')
        }
    }
    finally {
        if ($null -ne $probe) { $probe.Dispose() }
    }

    return Open-GhostWorkspaceChildHandle -WorkspaceEntry $WorkspaceEntry -ParentHandle $ParentHandle -Name $Name -Directory $true -ExpectedFileId $probeInfo.FileId
}

function Open-GhostWorkspaceTargetHandle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][string[]]$Segments
    )

    if ($Segments.Count -eq 0) {
        return [pscustomobject]@{
            Handle = $WorkspaceEntry.RootHandle
            Info = [GhostZeroWorkspaceNativePath]::GetHandleInfo($WorkspaceEntry.RootHandle)
            OwnsHandle = $false
        }
    }

    $parentSegments = @()
    if ($Segments.Count -gt 1) {
        $parentSegments = @($Segments[0..($Segments.Count - 2)])
    }
    $parent = Open-GhostWorkspaceDirectoryHandle -WorkspaceEntry $WorkspaceEntry -Segments $parentSegments
    try {
        $probe = [GhostZeroWorkspaceNativePath]::OpenRelativeAny($parent.Handle, $Segments[-1])
        try {
            $probeInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($probe)
            if ($probeInfo.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber -or
                ($probeInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw [System.IO.InvalidDataException]::new('The requested workspace path is a reparse point or changed volume.')
            }
        }
        finally {
            $probe.Dispose()
        }

        $isDirectory = ($probeInfo.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0
        $target = Open-GhostWorkspaceChildHandle -WorkspaceEntry $WorkspaceEntry -ParentHandle $parent.Handle -Name $Segments[-1] -Directory $isDirectory -ExpectedFileId $probeInfo.FileId
        return [pscustomobject]@{
            Handle = $target.Handle
            Info = $target.Info
            OwnsHandle = $true
        }
    }
    finally {
        if ($parent.OwnsHandle) { $parent.Handle.Dispose() }
    }
}

function Get-GhostWorkspaceDirectoryEntries {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][Microsoft.Win32.SafeHandles.SafeFileHandle]$DirectoryHandle)

    $entries = New-Object 'System.Collections.Generic.List[object]'
    $restart = $true
    while ($true) {
        $batch = [GhostZeroWorkspaceNativePath]::EnumerateDirectoryBatch($DirectoryHandle, $restart)
        $restart = $false
        if ($batch.Count -eq 0) { break }
        foreach ($nativeEntry in $batch) {
            if ($nativeEntry.Name -ceq '.' -or $nativeEntry.Name -ceq '..') { continue }
            $entries.Add($nativeEntry)
            if ($entries.Count -gt $script:GhostWorkspaceMaxEntries) {
                throw "Workspace inspection exceeds $($script:GhostWorkspaceMaxEntries) entries. Narrow the request."
            }
        }
    }
    return $entries.ToArray()
}

function Start-GhostWorkspaceAction {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Workspace)

    $entry = Get-GhostWorkspaceRegistryEntry -Workspace $Workspace
    if ($entry.Actions -ge $script:GhostWorkspaceMaxActions) {
        throw "Workspace action limit reached ($($script:GhostWorkspaceMaxActions) read/search actions). Narrow the task."
    }
    $entry.Actions++
    return $entry
}

function Register-GhostWorkspaceContextOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][object]$Output,
        [string[]]$RelativeFiles = @()
    )

    $serialized = ConvertTo-Json -InputObject $Output -Depth 8 -Compress
    $nextCharacters = $WorkspaceEntry.ContextCharacters + $serialized.Length
    $newFiles = @{}
    foreach ($path in $WorkspaceEntry.ContextFiles.Keys) { $newFiles[$path] = $true }
    foreach ($relativeFile in $RelativeFiles) {
        if (-not [string]::IsNullOrWhiteSpace($relativeFile)) {
            $newFiles[$relativeFile.ToLowerInvariant()] = $true
        }
    }

    if ($newFiles.Count -gt $script:GhostWorkspaceMaxContextFiles) {
        throw "Workspace context limit reached (maximum $($script:GhostWorkspaceMaxContextFiles) files). Narrow the inspection request."
    }
    if ($nextCharacters -gt $script:GhostWorkspaceMaxContextCharacters) {
        $formattedLimit = $script:GhostWorkspaceMaxContextCharacters.ToString('N0', [System.Globalization.CultureInfo]::InvariantCulture)
        throw "Workspace context limit reached (maximum $formattedLimit characters). Narrow the inspection request."
    }
    $estimatedTokens = [Math]::Ceiling($nextCharacters / 4.0)
    if ($estimatedTokens -gt $script:GhostWorkspaceMaxEstimatedInputTokens) {
        throw "Estimated input context exceeds $($script:GhostWorkspaceMaxEstimatedInputTokens) tokens. Narrow the inspection request."
    }

    $WorkspaceEntry.ContextFiles = $newFiles
    $WorkspaceEntry.ContextCharacters = $nextCharacters
}

function Get-GhostWorkspaceListing {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [string]$RelativePath = '.',
        [switch]$Recurse
    )

    $entry = Start-GhostWorkspaceAction -Workspace $Workspace
    $start = Assert-GhostWorkspacePathForAccess -Workspace $Workspace -RelativePath $RelativePath
    if ($start.Depth -gt $script:GhostWorkspaceMaxDepth) {
        throw "Workspace directory depth exceeds $($script:GhostWorkspaceMaxDepth). Narrow the inspection path."
    }
    $startDirectory = Open-GhostWorkspaceDirectoryHandle -WorkspaceEntry $entry -Segments $start.Segments

    $queue = New-Object 'System.Collections.Generic.Queue[object]'
    $queue.Enqueue([pscustomobject]@{
        Handle = $startDirectory.Handle
        OwnsHandle = $startDirectory.OwnsHandle
        RelativePath = $start.RelativePath
        Depth = $start.Depth
    })
    $results = New-Object 'System.Collections.Generic.List[object]'
    $visitedEntries = 0
    try {
        while ($queue.Count -gt 0) {
            $current = $queue.Dequeue()
            try {
                $nativeEntries = Get-GhostWorkspaceDirectoryEntries -DirectoryHandle $current.Handle
                foreach ($nativeEntry in $nativeEntries) {
                    $visitedEntries++
                    if ($visitedEntries -gt $script:GhostWorkspaceMaxEntries) {
                        throw "Directory listing exceeds $($script:GhostWorkspaceMaxEntries) entries. Narrow the inspection request."
                    }
                    if ($nativeEntry.Name -ceq '.' -or $nativeEntry.Name -ceq '..') { continue }

                    $relativeChild = if ($current.RelativePath -ceq '.') { $nativeEntry.Name } else { $current.RelativePath + '\' + $nativeEntry.Name }
                    if (Test-GhostWorkspaceExcludedDirectory -RelativePath $relativeChild) { continue }
                    if (Test-GhostWorkspaceSensitiveFileName -RelativePath $relativeChild) { continue }
                    if (($nativeEntry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { continue }

                    $isDirectory = ($nativeEntry.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0
                    $childDepth = $current.Depth + 1
                    if ($isDirectory -and $childDepth -gt $script:GhostWorkspaceMaxDepth) { continue }

                    Invoke-GhostWorkspaceTestSeam -Stage 'BeforeChildOpen' -Data $nativeEntry
                    $child = Open-GhostWorkspaceChildHandle -WorkspaceEntry $entry -ParentHandle $current.Handle -Name $nativeEntry.Name -Directory $isDirectory -ExpectedFileId $nativeEntry.FileId
                    try {
                        Invoke-GhostWorkspaceTestSeam -Stage 'AfterChildOpen' -Data ([pscustomobject]@{ Entry = $nativeEntry; Handle = $child.Handle })
                        $length = if ($isDirectory) { $null } else { $child.Info.Length }
                        $results.Add([pscustomobject]@{
                            RelativePath = $relativeChild
                            Name = $nativeEntry.Name
                            Type = if ($isDirectory) { 'Directory' } else { 'File' }
                            LengthBytes = $length
                            WithinSizeLimit = if ($isDirectory) { $null } else { $length -le $script:GhostWorkspaceMaxFileBytes }
                        })

                        if ($Recurse -and $isDirectory -and $childDepth -le $script:GhostWorkspaceMaxDepth) {
                            $queue.Enqueue([pscustomobject]@{
                                Handle = $child.Handle
                                OwnsHandle = $true
                                RelativePath = $relativeChild
                                Depth = $childDepth
                            })
                            $child = $null
                        }
                    }
                    finally {
                        if ($null -ne $child) { $child.Handle.Dispose() }
                    }
                }
            }
            finally {
                if ($current.OwnsHandle) { $current.Handle.Dispose() }
            }
        }

        $result = [pscustomobject]@{
            WorkspaceRoot = $entry.RootPath
            RelativePath = $start.RelativePath
            Recursive = [bool]$Recurse
            Entries = @($results.ToArray())
        }
        Register-GhostWorkspaceContextOutput -WorkspaceEntry $entry -Output $result
        return $result
    }
    finally {
        while ($queue.Count -gt 0) {
            $pending = $queue.Dequeue()
            if ($pending.OwnsHandle) { $pending.Handle.Dispose() }
        }
    }
}

function Get-GhostWorkspaceDecodedText {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)

    if ($Bytes.Length -ge 4 -and
        (($Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE -and $Bytes[2] -eq 0x00 -and $Bytes[3] -eq 0x00) -or
         ($Bytes[0] -eq 0x00 -and $Bytes[1] -eq 0x00 -and $Bytes[2] -eq 0xFE -and $Bytes[3] -eq 0xFF))) {
        throw [System.IO.InvalidDataException]::new('Unsupported text encoding; use UTF-8 or UTF-16 text.')
    }

    try {
        if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
            $encoding = [System.Text.UTF8Encoding]::new($false, $true)
            $text = $encoding.GetString($Bytes, 3, $Bytes.Length - 3)
        }
        elseif ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE) {
            $encoding = [System.Text.UnicodeEncoding]::new($false, $true, $true)
            $text = $encoding.GetString($Bytes, 2, $Bytes.Length - 2)
        }
        elseif ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFE -and $Bytes[1] -eq 0xFF) {
            $encoding = [System.Text.UnicodeEncoding]::new($true, $true, $true)
            $text = $encoding.GetString($Bytes, 2, $Bytes.Length - 2)
        }
        else {
            $encoding = [System.Text.UTF8Encoding]::new($false, $true)
            $text = $encoding.GetString($Bytes)
        }
    }
    catch [System.Text.DecoderFallbackException] {
        throw [System.IO.InvalidDataException]::new('The file is binary or uses an unsupported text encoding.')
    }

    $controlCount = 0
    foreach ($character in $text.ToCharArray()) {
        if ([char]::IsControl($character) -and $character -ne "`r" -and $character -ne "`n" -and $character -ne "`t" -and $character -ne "`f") {
            $controlCount++
        }
    }
    if ($text.Contains([char]0) -or ($text.Length -gt 0 -and $controlCount / [double]$text.Length -gt 0.01)) {
        throw [System.IO.InvalidDataException]::new('The file appears to be binary.')
    }
    return [pscustomobject]@{ Text = $text; Encoding = $encoding.WebName }
}

function Test-GhostWorkspaceSensitiveContent {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Text)

    if ($Text -match '(?im)-----BEGIN (?:(?:RSA |EC |DSA |OPENSSH |ENCRYPTED |PGP )?PRIVATE KEY(?: BLOCK)?)-----') {
        return $true
    }
    if ($Text -match '(?im)(?:^|[;,\s{?&])["'']?(?:password|passwd|pwd|secret|client[_-]?secret|api[_-]?key|access[_-]?token|refresh[_-]?token|authorization|connectionstring|private[_-]?key|database[_-]?url|db[_-]?url|mongo(?:db)?[_-]?(?:url|uri)|redis[_-]?url|jdbc[_-]?url|user[_\s-]*id|uid)["'']?\s*[:=]\s*(?:"[^"\r\n]+"|''[^''\r\n]+''|[^\s,;}]+)') {
        return $true
    }
    if ($Text -match '(?i)\b[a-z][a-z0-9+.-]*://[^/\s:@]+:[^@\s/]+@') {
        return $true
    }
    if ($Text -match '(?i)\b(?:AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|gsk_[A-Za-z0-9_-]{20,}|sk-[A-Za-z0-9_-]{20,})\b') {
        return $true
    }
    if ($Text -match '(?im)^\s*(?:GROQ_API_KEY|AWS_SECRET_ACCESS_KEY|AWS_ACCESS_KEY_ID|AZURE_CLIENT_SECRET|GOOGLE_APPLICATION_CREDENTIALS)\s*=\s*(?:"[^"\r\n]+"|''[^''\r\n]+''|[A-Za-z0-9_+/=-]{8,})') {
        return $true
    }
    return $false
}

function Read-GhostWorkspaceTextFromHandle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][Microsoft.Win32.SafeHandles.SafeFileHandle]$Handle,
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [switch]$ForSearch,
        [object]$ExpectedFileId
    )

    $initialInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($Handle)
    if ($initialInfo.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber -or
        ($initialInfo.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0 -or
        ($initialInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw [System.IO.InvalidDataException]::new('The requested workspace object is not an eligible regular file.')
    }
    if ($null -ne $ExpectedFileId -and [UInt64]$ExpectedFileId -ne $initialInfo.FileId) {
        throw [System.IO.IOException]::new('A workspace file changed identity during search.')
    }
    if ($initialInfo.NumberOfLinks -gt 1) {
        throw [System.IO.InvalidDataException]::new('Files with multiple hard links are not allowed in the selected workspace.')
    }
    if ($initialInfo.Length -gt $script:GhostWorkspaceMaxFileBytes) {
        throw [System.IO.InvalidDataException]::new('The file exceeds the 1 MiB inspection limit. Select a smaller file or narrow the request.')
    }

    Invoke-GhostWorkspaceTestSeam -Stage 'BeforeFileRead' -Data ([pscustomobject]@{ Handle = $Handle; RelativePath = $RelativePath })
    $bytes = [GhostZeroWorkspaceNativePath]::ReadFileBounded($Handle, $script:GhostWorkspaceMaxFileBytes)
    $finalInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($Handle)
    if ($finalInfo.VolumeSerialNumber -ne $initialInfo.VolumeSerialNumber -or
        $finalInfo.FileId -ne $initialInfo.FileId -or
        $finalInfo.NumberOfLinks -gt 1 -or
        $finalInfo.Length -ne $initialInfo.Length -or
        $finalInfo.LastWriteTime -ne $initialInfo.LastWriteTime) {
        throw [System.IO.IOException]::new('The workspace file changed during inspection.')
    }

    $decoded = Get-GhostWorkspaceDecodedText -Bytes $bytes
    $text = $decoded.Text
    if (Test-GhostWorkspaceSensitiveContent -Text $text) {
        throw [System.IO.InvalidDataException]::new('The file appears to contain credentials or private key material and was not exposed.')
    }
    if (-not $ForSearch -and $text.Length -gt $script:GhostWorkspaceMaxFileCharacters) {
        throw [System.IO.InvalidDataException]::new('Extracted text exceeds the 16 KiB per-file limit. Narrow the inspection request or use text search.')
    }
    return [pscustomobject]@{
        RelativePath = $RelativePath
        Text = $text
        LengthBytes = $bytes.Length
        Encoding = $decoded.Encoding
    }
}

function Read-GhostWorkspaceRawText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [switch]$ForSearch
    )

    $resolved = Assert-GhostWorkspacePathForAccess -Workspace $Workspace -RelativePath $RelativePath
    if ($resolved.Segments.Count -eq 0) {
        throw [System.IO.InvalidDataException]::new('The requested workspace path is not a file.')
    }
    if (Test-GhostWorkspaceSensitiveFileName -RelativePath $resolved.RelativePath) {
        throw [System.IO.InvalidDataException]::new('The requested file is excluded because it may contain credentials or a private key.')
    }
    if (Test-GhostWorkspaceExcludedDirectory -RelativePath $resolved.RelativePath) {
        throw [System.IO.InvalidDataException]::new('The requested file is inside an excluded directory.')
    }

    $parentSegments = @()
    if ($resolved.Segments.Count -gt 1) {
        $parentSegments = @($resolved.Segments[0..($resolved.Segments.Count - 2)])
    }
    $parent = Open-GhostWorkspaceDirectoryHandle -WorkspaceEntry $resolved.Entry -Segments $parentSegments
    $file = $null
    try {
        Invoke-GhostWorkspaceTestSeam -Stage 'BeforeChildOpen' -Data ([pscustomobject]@{ Name = $resolved.Segments[-1]; RelativePath = $resolved.RelativePath })
        $file = Open-GhostWorkspaceChildHandle -WorkspaceEntry $resolved.Entry -ParentHandle $parent.Handle -Name $resolved.Segments[-1] -Directory $false
        try {
            Invoke-GhostWorkspaceTestSeam -Stage 'AfterChildOpen' -Data ([pscustomobject]@{ Name = $resolved.Segments[-1]; Handle = $file.Handle; RelativePath = $resolved.RelativePath })
            return Read-GhostWorkspaceTextFromHandle -WorkspaceEntry $resolved.Entry -Handle $file.Handle -RelativePath $resolved.RelativePath -ForSearch:$ForSearch
        }
        finally {
            $file.Handle.Dispose()
        }
    }
    finally {
        if ($parent.OwnsHandle) { $parent.Handle.Dispose() }
    }
}

function Get-GhostWorkspaceDirectoryForEdit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][string[]]$Segments
    )

    if ($Segments.Count -eq 0) {
        if (-not $WorkspaceEntry.RootCanEdit) {
            throw [System.IO.IOException]::new('The selected workspace directory does not permit safe atomic replacement.')
        }
        return [pscustomobject]@{ Handle = $WorkspaceEntry.RootHandle; OwnsHandle = $false }
    }

    $current = $WorkspaceEntry.RootHandle
    $ownsCurrent = $false
    try {
        for ($index = 0; $index -lt $Segments.Count; $index++) {
            $segment = $Segments[$index]
            $child = if ($index -eq ($Segments.Count - 1)) {
                [GhostZeroWorkspaceNativePath]::OpenRelativeDirectoryForEdit($current, $segment)
            }
            else {
                [GhostZeroWorkspaceNativePath]::OpenRelative($current, $segment, $true)
            }
            try {
                $info = [GhostZeroWorkspaceNativePath]::GetHandleInfo($child)
                if ($info.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber -or
                    ($info.Attributes -band [System.IO.FileAttributes]::Directory) -eq 0 -or
                    ($info.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw [System.IO.InvalidDataException]::new('A workspace directory changed identity during edit preparation.')
                }
            }
            catch {
                $child.Dispose()
                throw
            }
            if ($ownsCurrent) { $current.Dispose() }
            $current = $child
            $ownsCurrent = $true
        }
        $result = [pscustomobject]@{ Handle = $current; OwnsHandle = $ownsCurrent }
        $current = $null
        return $result
    }
    finally {
        if ($ownsCurrent -and $null -ne $current) { $current.Dispose() }
    }
}

function Get-GhostWorkspaceEditSnapshot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$WorkspaceEntry,
        [Parameter(Mandatory = $true)][Microsoft.Win32.SafeHandles.SafeFileHandle]$ParentHandle,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [switch]$AllowMissing
    )

    $handle = $null
    try {
        $handle = [GhostZeroWorkspaceNativePath]::TryOpenRelativeAny($ParentHandle, $Name)
        if ($null -eq $handle) {
            if ($AllowMissing) {
                return [pscustomobject]@{
                    Exists = $false
                    RelativePath = $RelativePath
                    Bytes = [byte[]]@()
                    Text = ''
                    Hash = $null
                    FileId = $null
                }
            }
            throw [System.IO.FileNotFoundException]::new('The requested workspace file does not exist.')
        }

        $initial = [GhostZeroWorkspaceNativePath]::GetHandleInfo($handle)
        if ($initial.VolumeSerialNumber -ne $WorkspaceEntry.RootVolumeSerialNumber -or
            ($initial.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0 -or
            ($initial.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw [System.IO.InvalidDataException]::new('Only regular, non-reparse workspace files can be edited.')
        }
        if ($initial.NumberOfLinks -gt 1) {
            throw [System.IO.InvalidDataException]::new('Files with multiple hard links cannot be edited.')
        }
        if ($initial.Length -gt $script:GhostWorkspaceMaxFileBytes) {
            throw [System.IO.InvalidDataException]::new('The workspace file exceeds the 1 MiB edit limit.')
        }

        $bytes = [GhostZeroWorkspaceNativePath]::ReadFileBounded($handle, $script:GhostWorkspaceMaxFileBytes)
        $final = [GhostZeroWorkspaceNativePath]::GetHandleInfo($handle)
        if ($final.FileId -ne $initial.FileId -or
            $final.VolumeSerialNumber -ne $initial.VolumeSerialNumber -or
            $final.NumberOfLinks -gt 1 -or
            $final.Length -ne $initial.Length -or
            $final.LastWriteTime -ne $initial.LastWriteTime) {
            throw [System.IO.IOException]::new('The workspace file changed during edit preparation.')
        }

        $decoded = Get-GhostWorkspaceDecodedText -Bytes $bytes
        if ($decoded.Text.Length -gt $script:GhostWorkspaceMaxFileCharacters) {
            throw [System.IO.InvalidDataException]::new('Files larger than the 16 KiB text edit limit cannot be changed.')
        }
        if (Test-GhostWorkspaceSensitiveContent -Text $decoded.Text) {
            throw [System.IO.InvalidDataException]::new('Sensitive workspace content cannot be edited by the agent.')
        }
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try {
            $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
        }
        finally {
            $sha.Dispose()
        }
        return [pscustomobject]@{
            Exists = $true
            RelativePath = $RelativePath
            Bytes = $bytes
            Text = $decoded.Text
            Encoding = $decoded.Encoding
            Hash = $hash
            FileId = $initial.FileId
        }
    }
    finally {
        if ($null -ne $handle) { $handle.Dispose() }
    }
}

function Get-GhostWorkspaceEditBytes {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [byte[]]$ExistingBytes
    )

    if ($Text.Length -gt $script:GhostWorkspaceMaxFileCharacters) {
        throw 'Proposed file content exceeds the 16 KiB edit limit.'
    }
    if (Test-GhostWorkspaceSensitiveContent -Text $Text) {
        throw 'Proposed file content contains material that cannot be edited by the agent.'
    }

    if ($null -ne $ExistingBytes -and $ExistingBytes.Length -ge 3 -and
        $ExistingBytes[0] -eq 0xEF -and $ExistingBytes[1] -eq 0xBB -and $ExistingBytes[2] -eq 0xBF) {
        $body = [System.Text.UTF8Encoding]::new($false, $true).GetBytes($Text)
        $result = New-Object byte[] ($body.Length + 3)
        $result[0] = 0xEF; $result[1] = 0xBB; $result[2] = 0xBF
        [Array]::Copy($body, 0, $result, 3, $body.Length)
    }
    elseif ($null -ne $ExistingBytes -and $ExistingBytes.Length -ge 2 -and
        $ExistingBytes[0] -eq 0xFF -and $ExistingBytes[1] -eq 0xFE) {
        $body = [System.Text.UnicodeEncoding]::new($false, $false, $true).GetBytes($Text)
        $result = New-Object byte[] ($body.Length + 2)
        $result[0] = 0xFF; $result[1] = 0xFE
        [Array]::Copy($body, 0, $result, 2, $body.Length)
    }
    elseif ($null -ne $ExistingBytes -and $ExistingBytes.Length -ge 2 -and
        $ExistingBytes[0] -eq 0xFE -and $ExistingBytes[1] -eq 0xFF) {
        $body = [System.Text.UnicodeEncoding]::new($true, $false, $true).GetBytes($Text)
        $result = New-Object byte[] ($body.Length + 2)
        $result[0] = 0xFE; $result[1] = 0xFF
        [Array]::Copy($body, 0, $result, 2, $body.Length)
    }
    else {
        $result = [System.Text.UTF8Encoding]::new($false, $true).GetBytes($Text)
    }
    if ($result.Length -gt $script:GhostWorkspaceMaxFileBytes) {
        throw 'Proposed encoded file content exceeds the 1 MiB file limit.'
    }
    return ,$result
}

function Get-GhostWorkspaceUnifiedDiff {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [AllowEmptyString()][string]$OldText,
        [AllowEmptyString()][string]$NewText
    )

    $oldLines = @($OldText -split '\r\n|\n|\r')
    $newLines = @($NewText -split '\r\n|\n|\r')
    $builder = New-Object System.Text.StringBuilder
    [void]$builder.AppendLine("--- a/$RelativePath")
    [void]$builder.AppendLine("+++ b/$RelativePath")
    [void]$builder.AppendLine("@@ -1,$($oldLines.Count) +1,$($newLines.Count) @@")
    foreach ($line in $oldLines) { [void]$builder.AppendLine('-' + $line) }
    foreach ($line in $newLines) { [void]$builder.AppendLine('+' + $line) }
    return $builder.ToString()
}

function Get-GhostWorkspaceRecoveryRoot {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$WorkspaceRoot)

    $testData = [pscustomobject]@{ WorkspaceRoot = $WorkspaceRoot; RecoveryRoot = $null }
    Invoke-GhostWorkspaceTestSeam -Stage 'RecoveryRoot' -Data $testData
    $localData = if (-not [string]::IsNullOrWhiteSpace([string]$testData.RecoveryRoot)) {
        [string]$testData.RecoveryRoot
    }
    else {
        [Environment]::GetFolderPath([Environment+SpecialFolder]::LocalApplicationData)
    }
    if ([string]::IsNullOrWhiteSpace($localData)) {
        throw 'A local recovery location is unavailable; no workspace files were changed.'
    }
    $root = if (-not [string]::IsNullOrWhiteSpace([string]$testData.RecoveryRoot)) {
        [System.IO.Path]::GetFullPath($localData)
    }
    else {
        [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($localData, 'GHOSTZERO', 'recovery'))
    }
    $workspacePrefix = [System.IO.Path]::GetFullPath($WorkspaceRoot).TrimEnd('\') + '\'
    if ($root.StartsWith($workspacePrefix, [StringComparison]::OrdinalIgnoreCase) -or
        [System.StringComparer]::OrdinalIgnoreCase.Equals($root, $WorkspaceRoot.TrimEnd('\'))) {
        throw 'The recovery location must be outside the selected workspace.'
    }

    $current = [System.IO.Path]::GetPathRoot($root)
    $relative = $root.Substring($current.Length)
    foreach ($part in ($relative -split '[\\/]')) {
        if ([string]::IsNullOrEmpty($part)) { continue }
        $current = [System.IO.Path]::Combine($current, $part)
        if ([System.IO.Directory]::Exists($current)) {
            if (([System.IO.File]::GetAttributes($current) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw 'The local recovery location contains an unsupported reparse point.'
            }
        }
        elseif ([System.IO.File]::Exists($current)) {
            throw 'The local recovery location is not a directory.'
        }
    }

    if (-not [System.IO.Directory]::Exists($root)) {
        [void][System.IO.Directory]::CreateDirectory($root)
    }
    $acl = New-Object System.Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
    $inheritance = [System.Security.AccessControl.InheritanceFlags](
        [int][System.Security.AccessControl.InheritanceFlags]::ContainerInherit -bor
        [int][System.Security.AccessControl.InheritanceFlags]::ObjectInherit)
    $rule = [System.Security.AccessControl.FileSystemAccessRule]::new(
        $sid,
        [System.Security.AccessControl.FileSystemRights]::FullControl,
        $inheritance,
        [System.Security.AccessControl.PropagationFlags]::None,
        [System.Security.AccessControl.AccessControlType]::Allow)
    $acl.SetAccessRule($rule)
    [System.IO.Directory]::SetAccessControl($root, $acl)
    return $root
}

function Remove-GhostWorkspaceRecoveryTransaction {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not [System.IO.Directory]::Exists($Path) -or
        ([System.IO.File]::GetAttributes($Path) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw 'A recovery transaction directory could not be safely cleaned.'
    }
    foreach ($file in [System.IO.Directory]::GetFiles($Path)) {
        if (([System.IO.File]::GetAttributes($file) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'A recovery transaction contains an unsupported reparse point.'
        }
        [System.IO.File]::Delete($file)
    }
    foreach ($directory in [System.IO.Directory]::GetDirectories($Path)) {
        throw 'A recovery transaction contains an unexpected nested directory.'
    }
    [System.IO.Directory]::Delete($Path, $false)
}

function Get-GhostWorkspaceRecoveryUsage {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$RecoveryRoot)

    $limit = 100MB
    $cutoff = [DateTime]::UtcNow.AddDays(-7)
    $used = [long]0
    foreach ($directory in [System.IO.Directory]::GetDirectories($RecoveryRoot)) {
        if (([System.IO.File]::GetAttributes($directory) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'The local recovery store contains an unsupported reparse point.'
        }
        $info = New-Object System.IO.DirectoryInfo($directory)
        if ($info.LastWriteTimeUtc -lt $cutoff) {
            Remove-GhostWorkspaceRecoveryTransaction -Path $directory
            continue
        }
        foreach ($file in [System.IO.Directory]::GetFiles($directory)) {
            if (([System.IO.File]::GetAttributes($file) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw 'The local recovery store contains an unsupported reparse point.'
            }
            $used += (New-Object System.IO.FileInfo($file)).Length
            if ($used -gt $limit) {
                throw 'The 100 MiB local recovery limit is exhausted; no workspace files were changed.'
            }
        }
    }
    return $used
}

function Invoke-GhostWorkspaceEditTransaction {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][object[]]$Changes,
        [Parameter(Mandatory = $true)][scriptblock]$Approval,
        [System.Threading.CancellationToken]$CancellationToken = [System.Threading.CancellationToken]::None
    )

    if ($Changes.Count -lt 1 -or $Changes.Count -gt 5) {
        throw 'An edit transaction must contain between one and five files.'
    }
    $entry = Get-GhostWorkspaceRegistryEntry -Workspace $Workspace
    $prepared = New-Object 'System.Collections.Generic.List[object]'
    $seenPaths = @{}
    try {
        foreach ($change in $Changes) {
            if ($change -isnot [System.Management.Automation.PSCustomObject]) {
                throw 'AGENTZERO rejected a malformed edit change.'
            }
            $path = Get-GhostObjectProperty -Object $change -Name 'path'
            $newText = Get-GhostObjectProperty -Object $change -Name 'content'
            $propertyNames = @($change.PSObject.Properties | ForEach-Object { $_.Name })
            if ($propertyNames.Count -ne 2 -or $propertyNames -cnotcontains 'path' -or
                $propertyNames -cnotcontains 'content' -or
                $path -isnot [string] -or $newText -isnot [string]) {
                throw 'AGENTZERO rejected a malformed edit change.'
            }
            $resolved = Assert-GhostWorkspacePathForAccess -Workspace $Workspace -RelativePath $path
            if ($resolved.Segments.Count -eq 0) {
                throw 'The workspace root cannot be replaced by an edit.'
            }
            foreach ($segment in $resolved.Segments) {
                if ($segment -match '[\x00-\x1f<>:"|?*]') {
                    throw 'AGENTZERO rejected a path with terminal or Windows metacharacters.'
                }
            }
            $canonicalKey = $resolved.RelativePath.ToLowerInvariant()
            if ($seenPaths.ContainsKey($canonicalKey)) {
                throw 'An edit transaction cannot target the same file more than once.'
            }
            $seenPaths[$canonicalKey] = $true

            $parentSegments = @()
            if ($resolved.Segments.Count -gt 1) {
                $parentSegments = @($resolved.Segments[0..($resolved.Segments.Count - 2)])
            }
            $parentResult = Get-GhostWorkspaceDirectoryForEdit -WorkspaceEntry $entry -Segments $parentSegments
            $parent = $parentResult.Handle
            $ownsParentHandle = $parentResult.OwnsHandle
            $item = $null
            try {
                $snapshot = Get-GhostWorkspaceEditSnapshot -WorkspaceEntry $entry -ParentHandle $parent -Name $resolved.Segments[-1] -RelativePath $resolved.RelativePath -AllowMissing
                $bytes = Get-GhostWorkspaceEditBytes -Text $newText -ExistingBytes $(if ($snapshot.Exists) { $snapshot.Bytes } else { $null })
                if ($snapshot.Exists -and $newText -ceq $snapshot.Text) {
                    throw 'The proposed edit does not change the selected file.'
                }
                $item = [pscustomobject]@{
                    RelativePath = $resolved.RelativePath
                    Name = $resolved.Segments[-1]
                    ParentHandle = $parent
                    OwnsParentHandle = $ownsParentHandle
                    ParentFileId = [GhostZeroWorkspaceNativePath]::GetHandleInfo($parent).FileId
                    Exists = $snapshot.Exists
                    OriginalBytes = $snapshot.Bytes
                    OriginalText = $snapshot.Text
                    OriginalHash = $snapshot.Hash
                    OriginalFileId = $snapshot.FileId
                    NewText = $newText
                    NewBytes = $bytes
                    NewHash = $null
                    StagedHandle = $null
                    StagedName = $null
                    InstalledFileId = $null
                    Applied = $false
                    State = 'pending'
                }
                $sha = [System.Security.Cryptography.SHA256]::Create()
                try {
                    $item.NewHash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
                }
                finally { $sha.Dispose() }
                $parent = $null
                $ownsParentHandle = $false
                $prepared.Add($item)
            }
            finally {
                if ($ownsParentHandle -and $null -ne $parent) { $parent.Dispose() }
            }
        }

        $diffs = New-Object 'System.Collections.Generic.List[string]'
        foreach ($item in $prepared) {
            $oldText = if ($item.Exists) { $item.OriginalText } else { '' }
            $diffs.Add((Get-GhostWorkspaceUnifiedDiff -RelativePath $item.RelativePath -OldText $oldText -NewText $item.NewText))
        }
        $preview = [pscustomobject]@{
            Files = @($prepared | ForEach-Object { [pscustomobject]@{ Path = $_.RelativePath; Exists = $_.Exists } })
            Diff = ($diffs -join '')
        }
        if ($CancellationToken.IsCancellationRequested) {
            throw [System.OperationCanceledException]::new('Edit cancelled before approval.')
        }
        if (-not [bool](& $Approval $preview)) {
            return [pscustomobject]@{
                status = 'not_applied'
                message = 'The edit was not approved; no workspace files were changed.'
                files = @($prepared | ForEach-Object { [pscustomobject]@{ path = $_.RelativePath; state = 'not_applied' } })
                recovery_id = $null
            }
        }

        if ($CancellationToken.IsCancellationRequested) {
            throw [System.OperationCanceledException]::new('Edit cancelled before staging.')
        }
        $recoveryRoot = Get-GhostWorkspaceRecoveryRoot -WorkspaceRoot $entry.RootPath
        $recoveryUsed = Get-GhostWorkspaceRecoveryUsage -RecoveryRoot $recoveryRoot
        $backupBytes = [long]0
        foreach ($item in $prepared) { if ($item.Exists) { $backupBytes += $item.OriginalBytes.Length } }
        if ($recoveryUsed + $backupBytes -gt 100MB) {
            throw 'The 100 MiB local recovery limit is exhausted; no workspace files were changed.'
        }

        $recoveryId = [Guid]::NewGuid().ToString('N')
        $recoveryPath = [System.IO.Path]::Combine($recoveryRoot, $recoveryId)
        [void][System.IO.Directory]::CreateDirectory($recoveryPath)
        $manifest = New-Object 'System.Collections.Generic.List[object]'
        try {
            for ($index = 0; $index -lt $prepared.Count; $index++) {
                $item = $prepared[$index]
                if ($item.Exists) {
                    [System.IO.File]::WriteAllBytes([System.IO.Path]::Combine($recoveryPath, "$index.bin"), $item.OriginalBytes)
                }
                $manifest.Add([pscustomobject]@{
                    path = $item.RelativePath
                    existed = $item.Exists
                    original_sha256 = $item.OriginalHash
                    replacement_sha256 = $item.NewHash
                })
            }
            [System.IO.File]::WriteAllText(
                [System.IO.Path]::Combine($recoveryPath, 'manifest.json'),
                (ConvertTo-Json -InputObject @($manifest.ToArray()) -Depth 4 -Compress),
                [System.Text.UTF8Encoding]::new($false))
        }
        catch {
            Remove-GhostWorkspaceRecoveryTransaction -Path $recoveryPath
            throw 'Recovery copies could not be staged; no workspace files were changed.'
        }

        try {
            foreach ($item in $prepared) {
                if ($CancellationToken.IsCancellationRequested) {
                    throw [System.OperationCanceledException]::new('Edit cancelled before commit.')
                }
                $parentInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($item.ParentHandle)
                if ($parentInfo.FileId -ne $item.ParentFileId -or
                    $parentInfo.VolumeSerialNumber -ne $entry.RootVolumeSerialNumber) {
                    throw [System.IO.IOException]::new('A workspace edit directory changed identity.')
                }
                $current = Get-GhostWorkspaceEditSnapshot -WorkspaceEntry $entry -ParentHandle $item.ParentHandle -Name $item.Name -RelativePath $item.RelativePath -AllowMissing
                if ($item.Exists) {
                    if (-not $current.Exists -or $current.FileId -ne $item.OriginalFileId -or $current.Hash -cne $item.OriginalHash) {
                        throw [System.IO.IOException]::new('A workspace file changed after the edit preview; the transaction was aborted.')
                    }
                }
                elseif ($current.Exists) {
                    throw [System.IO.IOException]::new('A new workspace target appeared after the edit preview; the transaction was aborted.')
                }

                $item.StagedName = '.ghostzero-stage-' + [Guid]::NewGuid().ToString('N') + '.tmp'
                $item.StagedHandle = [GhostZeroWorkspaceNativePath]::CreateStagedFile($item.ParentHandle, $item.StagedName)
                [GhostZeroWorkspaceNativePath]::WriteStagedFile($item.StagedHandle, $item.NewBytes)
                $stagedInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($item.StagedHandle)
                if (($stagedInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 -or
                    $stagedInfo.NumberOfLinks -gt 1 -or $stagedInfo.Length -ne $item.NewBytes.Length) {
                    throw [System.IO.IOException]::new('A staged workspace replacement failed identity verification.')
                }
            }
            foreach ($item in $prepared) {
                Invoke-GhostWorkspaceTestSeam -Stage 'BeforeEditReplace' -Data $item
                if ($CancellationToken.IsCancellationRequested) {
                    throw [System.OperationCanceledException]::new('Edit cancelled during commit.')
                }
                $current = Get-GhostWorkspaceEditSnapshot -WorkspaceEntry $entry -ParentHandle $item.ParentHandle -Name $item.Name -RelativePath $item.RelativePath -AllowMissing
                if ($item.Exists) {
                    if (-not $current.Exists -or $current.FileId -ne $item.OriginalFileId -or $current.Hash -cne $item.OriginalHash) {
                        throw [System.IO.IOException]::new('A workspace file changed immediately before replacement.')
                    }
                }
                elseif ($current.Exists) {
                    throw [System.IO.IOException]::new('A new workspace target appeared immediately before replacement.')
                }
                [GhostZeroWorkspaceNativePath]::RenameRelative($item.StagedHandle, $item.ParentHandle, $item.Name, $item.Exists)
                $item.Applied = $true
                $item.State = 'applied'
                $item.InstalledFileId = [GhostZeroWorkspaceNativePath]::GetHandleInfo($item.StagedHandle).FileId
                $item.StagedHandle.Dispose()
                $item.StagedHandle = $null
                $verified = Get-GhostWorkspaceEditSnapshot -WorkspaceEntry $entry -ParentHandle $item.ParentHandle -Name $item.Name -RelativePath $item.RelativePath
                if ($verified.Hash -cne $item.NewHash -or $verified.FileId -ne $item.InstalledFileId) {
                    throw [System.IO.IOException]::new('A workspace replacement failed post-write verification.')
                }
                $item.State = 'verified'
            }
        }
        catch {
            $failure = $_
            Write-Verbose ("Edit transaction failure: " + $failure.Exception.Message)
            $rollbackFailed = $false
            for ($index = $prepared.Count - 1; $index -ge 0; $index--) {
                $item = $prepared[$index]
                if (-not $item.Applied) { continue }
                try {
                    $current = Get-GhostWorkspaceEditSnapshot -WorkspaceEntry $entry -ParentHandle $item.ParentHandle -Name $item.Name -RelativePath $item.RelativePath -AllowMissing
                    if (-not $current.Exists -or $current.FileId -ne $item.InstalledFileId -or $current.Hash -cne $item.NewHash) {
                        throw 'The installed file changed before rollback.'
                    }
                    if ($item.Exists) {
                        $rollbackName = '.ghostzero-rollback-' + [Guid]::NewGuid().ToString('N') + '.tmp'
                        $rollbackHandle = [GhostZeroWorkspaceNativePath]::CreateStagedFile($item.ParentHandle, $rollbackName)
                        $rollbackInstalled = $false
                        try {
                            [GhostZeroWorkspaceNativePath]::WriteStagedFile($rollbackHandle, $item.OriginalBytes)
                            [GhostZeroWorkspaceNativePath]::RenameRelative($rollbackHandle, $item.ParentHandle, $item.Name, $true)
                            $rollbackInstalled = $true
                        }
                        finally {
                            if ($null -ne $rollbackHandle) {
                                if (-not $rollbackInstalled) {
                                    try { [GhostZeroWorkspaceNativePath]::DeleteFileByHandle($rollbackHandle) }
                                    catch { Write-Warning 'An uninstalled rollback staging file could not be removed safely.' }
                                }
                                $rollbackHandle.Dispose()
                            }
                        }
                        $restored = Get-GhostWorkspaceEditSnapshot -WorkspaceEntry $entry -ParentHandle $item.ParentHandle -Name $item.Name -RelativePath $item.RelativePath
                        $originalHash = $item.OriginalHash
                        if ($restored.Hash -cne $originalHash) { throw 'The original workspace file could not be verified after rollback.' }
                        $item.State = 'rolled_back'
                    }
                    else {
                        $deleteHandle = [GhostZeroWorkspaceNativePath]::OpenRelativeForDelete($item.ParentHandle, $item.Name)
                        try {
                            $deleteInfo = [GhostZeroWorkspaceNativePath]::GetHandleInfo($deleteHandle)
                            if ($deleteInfo.FileId -ne $item.InstalledFileId) {
                                throw 'The newly created workspace file changed before rollback.'
                            }
                            [GhostZeroWorkspaceNativePath]::DeleteFileByHandle($deleteHandle)
                        }
                        finally { $deleteHandle.Dispose() }
                        $item.State = 'rolled_back'
                    }
                }
                catch {
                    $item.State = 'recovery_required'
                    $rollbackFailed = $true
                }
            }
            $status = if ($rollbackFailed) { 'partial_failure' } else { 'rolled_back' }
            return [pscustomobject]@{
                status = $status
                message = if ($rollbackFailed) { 'The transaction failed and one or more files require recovery from the retained snapshot.' } else { 'The transaction failed; applied files were rolled back and verified.' }
                files = @($prepared | ForEach-Object { [pscustomobject]@{ path = $_.RelativePath; state = $_.State } })
                recovery_id = $recoveryId
                recovery_path = $recoveryPath
                error = 'The workspace edit transaction did not complete successfully.'
            }
        }

        return [pscustomobject]@{
            status = 'applied'
            message = 'All approved edits were atomically installed and verified.'
            files = @($prepared | ForEach-Object { [pscustomobject]@{ path = $_.RelativePath; state = $_.State; sha256 = $_.NewHash } })
            recovery_id = $recoveryId
            recovery_path = $recoveryPath
        }
    }
    finally {
        foreach ($item in $prepared) {
            if ($null -ne $item.StagedHandle) {
                try {
                    [GhostZeroWorkspaceNativePath]::DeleteFileByHandle($item.StagedHandle)
                }
                catch { Write-Warning 'A temporary edit staging file could not be removed safely; inspect the selected workspace before continuing.' }
                $item.StagedHandle.Dispose()
            }
            if ($item.OwnsParentHandle -and $null -ne $item.ParentHandle) { $item.ParentHandle.Dispose() }
            $item.OriginalBytes = $null
            $item.NewBytes = $null
        }
    }
}

function Read-GhostWorkspaceFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [Parameter(Mandatory = $true)][string]$RelativePath
    )

    $entry = Start-GhostWorkspaceAction -Workspace $Workspace
    $file = Read-GhostWorkspaceRawText -Workspace $Workspace -RelativePath $RelativePath
    $result = [pscustomobject]@{
        RelativePath = $file.RelativePath
        Text = $file.Text
        LengthBytes = $file.LengthBytes
        Encoding = $file.Encoding
    }
    Register-GhostWorkspaceContextOutput -WorkspaceEntry $entry -Output $result -RelativeFiles @($file.RelativePath)
    return $result
}

function Add-GhostWorkspaceSearchFileMatches {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$File,
        [Parameter(Mandatory = $true)][string]$Query,
        [Parameter(Mandatory = $true)][System.StringComparison]$Comparison,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$MatchList,
        [Parameter(Mandatory = $true)][hashtable]$MatchedFiles
    )

    $lines = $File.Text -split '\r?\n'
    for ($lineIndex = 0; $lineIndex -lt $lines.Count; $lineIndex++) {
        if ($lines[$lineIndex].IndexOf($Query, $Comparison) -lt 0) { continue }
        if ($MatchList.Count -ge $script:GhostWorkspaceMaxSearchResults) {
            throw "Search exceeds $($script:GhostWorkspaceMaxSearchResults) results. Narrow the search request."
        }

        $line = $lines[$lineIndex]
        $snippet = $line
        if ($snippet.Length -gt $script:GhostWorkspaceMaxSearchSnippetCharacters) {
            $matchIndex = $line.IndexOf($Query, $Comparison)
            $startIndex = [Math]::Max(0, $matchIndex - 60)
            $length = [Math]::Min($script:GhostWorkspaceMaxSearchSnippetCharacters - 2, $line.Length - $startIndex)
            $snippet = $line.Substring($startIndex, $length)
            if ($startIndex -gt 0) { $snippet = '…' + $snippet }
            if ($startIndex + $length -lt $line.Length) { $snippet += '…' }
        }
        $MatchList.Add([pscustomobject]@{
            RelativePath = $File.RelativePath
            LineNumber = $lineIndex + 1
            Snippet = $snippet
        })
        $MatchedFiles[$File.RelativePath.ToLowerInvariant()] = $File.RelativePath
    }
}

function Search-GhostWorkspaceText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Workspace,
        [Parameter(Mandatory = $true)][string]$Query,
        [string]$RelativePath = '.',
        [switch]$CaseSensitive
    )

    $entry = Start-GhostWorkspaceAction -Workspace $Workspace
    if ([string]::IsNullOrWhiteSpace($Query)) {
        throw 'A non-empty literal search string is required.'
    }
    if ($Query.Length -gt 256) {
        throw 'Search text is limited to 256 characters. Narrow the search request.'
    }

    $start = Assert-GhostWorkspacePathForAccess -Workspace $Workspace -RelativePath $RelativePath
    $target = Open-GhostWorkspaceTargetHandle -WorkspaceEntry $entry -Segments $start.Segments
    $matches = New-Object 'System.Collections.Generic.List[object]'
    $matchedFiles = @{}
    $comparison = if ($CaseSensitive) { [System.StringComparison]::Ordinal } else { [System.StringComparison]::OrdinalIgnoreCase }
    $skippedFiles = 0
    $scannedFiles = 0
    $queue = New-Object 'System.Collections.Generic.Queue[object]'

    try {
        if (($target.Info.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0) {
            if ($start.Depth -gt $script:GhostWorkspaceMaxDepth) {
                throw "Search directory depth exceeds $($script:GhostWorkspaceMaxDepth). Narrow the search path."
            }
            $queue.Enqueue([pscustomobject]@{
                Handle = $target.Handle
                OwnsHandle = $target.OwnsHandle
                RelativePath = $start.RelativePath
                Depth = $start.Depth
            })
            $target = $null
        }
        else {
            if (Test-GhostWorkspaceSensitiveFileName -RelativePath $start.RelativePath) {
                throw [System.IO.InvalidDataException]::new('The requested file is excluded because it may contain credentials or a private key.')
            }
            if (Test-GhostWorkspaceExcludedDirectory -RelativePath $start.RelativePath) {
                throw [System.IO.InvalidDataException]::new('The requested file is inside an excluded directory.')
            }
            $scannedFiles++
            try {
                $file = Read-GhostWorkspaceTextFromHandle -WorkspaceEntry $entry -Handle $target.Handle -RelativePath $start.RelativePath -ForSearch -ExpectedFileId $target.Info.FileId
                Add-GhostWorkspaceSearchFileMatches -File $file -Query $Query -Comparison $comparison -MatchList $matches -MatchedFiles $matchedFiles
            }
            catch [System.IO.InvalidDataException] {
                $skippedFiles++
            }
        }

        $visitedEntries = 0
        while ($queue.Count -gt 0) {
            $current = $queue.Dequeue()
            try {
                $nativeEntries = Get-GhostWorkspaceDirectoryEntries -DirectoryHandle $current.Handle
                foreach ($nativeEntry in $nativeEntries) {
                    $visitedEntries++
                    if ($visitedEntries -gt $script:GhostWorkspaceMaxEntries) {
                        throw "Search scope exceeds $($script:GhostWorkspaceMaxEntries) entries. Narrow the search path."
                    }
                    if ($nativeEntry.Name -ceq '.' -or $nativeEntry.Name -ceq '..') { continue }

                    $relativeChild = if ($current.RelativePath -ceq '.') { $nativeEntry.Name } else { $current.RelativePath + '\' + $nativeEntry.Name }
                    if (Test-GhostWorkspaceExcludedDirectory -RelativePath $relativeChild) { continue }
                    if (Test-GhostWorkspaceSensitiveFileName -RelativePath $relativeChild) { continue }
                    if (($nativeEntry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { continue }

                    $isDirectory = ($nativeEntry.Attributes -band [System.IO.FileAttributes]::Directory) -ne 0
                    $depth = $current.Depth + 1
                    if ($isDirectory -and $depth -gt $script:GhostWorkspaceMaxDepth) { continue }

                    Invoke-GhostWorkspaceTestSeam -Stage 'BeforeChildOpen' -Data $nativeEntry
                    $child = $null
                    try {
                        $child = Open-GhostWorkspaceChildHandle -WorkspaceEntry $entry -ParentHandle $current.Handle -Name $nativeEntry.Name -Directory $isDirectory -ExpectedFileId $nativeEntry.FileId
                        Invoke-GhostWorkspaceTestSeam -Stage 'AfterChildOpen' -Data ([pscustomobject]@{ Entry = $nativeEntry; Handle = $child.Handle })
                        if ($isDirectory) {
                            $queue.Enqueue([pscustomobject]@{
                                Handle = $child.Handle
                                OwnsHandle = $true
                                RelativePath = $relativeChild
                                Depth = $depth
                            })
                            $child = $null
                        }
                        else {
                            $scannedFiles++
                            try {
                                $file = Read-GhostWorkspaceTextFromHandle -WorkspaceEntry $entry -Handle $child.Handle -RelativePath $relativeChild -ForSearch -ExpectedFileId $nativeEntry.FileId
                                Add-GhostWorkspaceSearchFileMatches -File $file -Query $Query -Comparison $comparison -MatchList $matches -MatchedFiles $matchedFiles
                            }
                            catch [System.IO.InvalidDataException] {
                                $skippedFiles++
                            }
                        }
                    }
                    catch [System.IO.InvalidDataException] {
                        $skippedFiles++
                    }
                    finally {
                        if ($null -ne $child) { $child.Handle.Dispose() }
                    }
                }
            }
            finally {
                if ($current.OwnsHandle) { $current.Handle.Dispose() }
            }
        }

        $result = [pscustomobject]@{
            Query = $Query
            RelativePath = $start.RelativePath
            ScannedFiles = $scannedFiles
            SkippedIneligibleFiles = $skippedFiles
            Matches = @($matches.ToArray())
        }
        Register-GhostWorkspaceContextOutput -WorkspaceEntry $entry -Output $result -RelativeFiles @($matchedFiles.Values)
        return $result
    }
    finally {
        if ($null -ne $target -and $target.OwnsHandle) { $target.Handle.Dispose() }
        while ($queue.Count -gt 0) {
            $pending = $queue.Dequeue()
            if ($pending.OwnsHandle) { $pending.Handle.Dispose() }
        }
    }
}
