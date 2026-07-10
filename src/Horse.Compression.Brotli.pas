unit Horse.Compression.Brotli;

{$IF DEFINED(FPC)}
  {$MODE DELPHI}{$H+}
{$ENDIF}

interface

uses
  {$IF DEFINED(FPC)}
  SysUtils, Classes;
  {$ELSE}
  System.SysUtils, System.Classes;
  {$ENDIF}

{$IFDEF HORSE_COMPRESSION_BROTLI}
function BrotliCompress(const AInput: TStream; const AOutput: TStream): Boolean;
function IsBrotliAvailable: Boolean;
{$ENDIF}

implementation

{$IFDEF HORSE_COMPRESSION_BROTLI}
uses
  {$IF DEFINED(FPC)}
  dynlibs
  {$ELSEIF DEFINED(MSWINDOWS)}
  Winapi.Windows
  {$ELSE}
  Posix.Dlfcn
  {$ENDIF};

const
  {$IFDEF MSWINDOWS}
  BrotliLibName = 'brotlienc.dll';
  {$ELSEIF DEFINED(DARWIN)}
  BrotliLibName = 'libbrotlienc.dylib';
  {$ELSE}
  BrotliLibName = 'libbrotlienc.so';
  {$ENDIF}

  BROTLI_DEFAULT_QUALITY = 5;
  BROTLI_DEFAULT_WINDOW = 22;
  BROTLI_MODE_GENERIC = 0;

type
  TBrotliEncoderCompress = function(
    quality: Integer;
    lgwin: Integer;
    mode: Integer;
    input_size: NativeUInt;
    input_buffer: Pointer;
    var encoded_size: NativeUInt;
    encoded_buffer: Pointer
  ): Integer; cdecl;

var
  BrotliLibHandle: {$IF DEFINED(FPC)}TLibHandle{$ELSE}THandle{$ENDIF} = 0;
  BrotliEncoderCompressPtr: TBrotliEncoderCompress = nil;
  FBrotliAvailable: Boolean = False;
  FLoadAttempted: Boolean = False;

procedure LoadBrotli;
begin
  if FLoadAttempted then
    Exit;
  FLoadAttempted := True;

  {$IF DEFINED(FPC)}
  BrotliLibHandle := LoadLibrary(BrotliLibName);
  if BrotliLibHandle <> NilHandle then
  begin
    BrotliEncoderCompressPtr := GetProcAddress(BrotliLibHandle, 'BrotliEncoderCompress');
    FBrotliAvailable := Assigned(BrotliEncoderCompressPtr);
  end;
  {$ELSEIF DEFINED(MSWINDOWS)}
  BrotliLibHandle := LoadLibrary(BrotliLibName);
  if BrotliLibHandle <> 0 then
  begin
    BrotliEncoderCompressPtr := GetProcAddress(BrotliLibHandle, 'BrotliEncoderCompress');
    FBrotliAvailable := Assigned(BrotliEncoderCompressPtr);
  end;
  {$ELSE}
  BrotliLibHandle := dlopen(PChar(BrotliLibName), RTLD_LAZY);
  if BrotliLibHandle <> nil then
  begin
    BrotliEncoderCompressPtr := dlsym(BrotliLibHandle, 'BrotliEncoderCompress');
    FBrotliAvailable := Assigned(BrotliEncoderCompressPtr);
  end;
  {$ENDIF}
end;

function IsBrotliAvailable: Boolean;
begin
  LoadBrotli;
  Result := FBrotliAvailable;
end;

function BrotliCompress(const AInput: TStream; const AOutput: TStream): Boolean;
var
  LInputBuffer, LOutputBuffer: TBytes;
  LInputSize, LOutputSize: NativeUInt;
begin
  Result := False;
  if not IsBrotliAvailable then
    Exit;

  LInputSize := AInput.Size - AInput.Position;
  if LInputSize = 0 then
  begin
    Result := True;
    Exit;
  end;

  SetLength(LInputBuffer, LInputSize);
  AInput.Read(LInputBuffer[0], LInputSize);

  LOutputSize := LInputSize + (LInputSize div 5) + 1024;
  SetLength(LOutputBuffer, LOutputSize);

  if BrotliEncoderCompressPtr(
    BROTLI_DEFAULT_QUALITY,
    BROTLI_DEFAULT_WINDOW,
    BROTLI_MODE_GENERIC,
    LInputSize,
    @LInputBuffer[0],
    LOutputSize,
    @LOutputBuffer[0]
  ) <> 0 then
  begin
    AOutput.Write(LOutputBuffer[0], LOutputSize);
    Result := True;
  end;
end;

initialization
finalization
  if BrotliLibHandle <> {$IF DEFINED(FPC)}NilHandle{$ELSE}0{$ENDIF} then
  begin
    {$IF DEFINED(FPC)}
    UnloadLibrary(BrotliLibHandle);
    {$ELSEIF DEFINED(MSWINDOWS)}
    FreeLibrary(BrotliLibHandle);
    {$ELSE}
    dlclose(BrotliLibHandle);
    {$ENDIF}
  end;
{$ENDIF}

end.
