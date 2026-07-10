unit Horse.Compression;

{$IF DEFINED(FPC)}
  {$MODE DELPHI}{$H+}
{$ENDIF}

interface

uses
{$IF DEFINED(FPC)}
  SysUtils, Classes, zstream, HTTPDefs, fpjson,
{$ELSE}
  System.Classes, System.ZLib, System.SysUtils, Web.HTTPApp, System.JSON,
{$ENDIF}
  Horse.Compression.Types,
  {$IFDEF HORSE_COMPRESSION_BROTLI}
  Horse.Compression.Brotli,
  {$ENDIF}
  Horse;

const
  COMPRESSION_THRESHOLD = 1024;

procedure Middleware(Req: THorseRequest; Res: THorseResponse; Next: {$IF DEFINED(FPC)}TNextProc{$ELSE}TProc{$ENDIF});
function Compression(const ACompressionThreshold: Integer = COMPRESSION_THRESHOLD): THorseCallback;

implementation

var
  CompressionThreshold: Integer;

function Compression(const ACompressionThreshold: Integer = COMPRESSION_THRESHOLD): THorseCallback;
begin
  CompressionThreshold := ACompressionThreshold;
  Result := Middleware;
end;

function IsCompressible(const AContentType: string): Boolean;
var
  LType: string;
begin
  LType := AContentType.Trim.ToLower;
  if LType.IsEmpty then
    Exit(True);

  Result := LType.StartsWith('text/') or
            LType.Contains('json') or
            LType.Contains('xml') or
            LType.Contains('javascript') or
            LType.Contains('svg') or
            LType.Contains('font') or
            LType.Contains('graphql');
end;

procedure Middleware(Req: THorseRequest; Res: THorseResponse; Next: {$IF DEFINED(FPC)}TNextProc{$ELSE}TProc{$ENDIF});
const
  ACCEPT_ENCODING = 'Accept-Encoding';
var
  LInputStream: TStream;
  LDestroyInputStream: Boolean;
  LMemoryStream: TMemoryStream;
  LAcceptEncoding: string;
  LZStream: {$IF DEFINED(FPC)}TCompressionStream{$ELSE}TZCompressionStream{$ENDIF};
  LResponseCompressionType: THorseCompressionType;
  LHasAlgorithm: Boolean;
  LSuccess: Boolean;
begin
  Next;

  if not IsCompressible(string(Res.RawWebResponse.ContentType)) then
    Exit;

  if Trim(Req.Headers[ACCEPT_ENCODING]) = EmptyStr then
    Exit;

  LAcceptEncoding := Req.Headers[ACCEPT_ENCODING].ToLower;
  LHasAlgorithm := False;
  LResponseCompressionType := THorseCompressionType.DEFLATE;

  {$IFDEF HORSE_COMPRESSION_BROTLI}
  if IsBrotliAvailable and (Pos('br', LAcceptEncoding) > 0) then
  begin
    LResponseCompressionType := THorseCompressionType.BROTLI;
    LHasAlgorithm := True;
  end
  else
  {$ENDIF}
  if Pos('gzip', LAcceptEncoding) > 0 then
  begin
    LResponseCompressionType := THorseCompressionType.GZIP;
    LHasAlgorithm := True;
  end
  else if Pos('deflate', LAcceptEncoding) > 0 then
  begin
    LResponseCompressionType := THorseCompressionType.DEFLATE;
    LHasAlgorithm := True;
  end;

  if not LHasAlgorithm then
    Exit;

  LInputStream := nil;
  LDestroyInputStream := False;

  try
    if Res.RawWebResponse.ContentStream <> nil then
    begin
      LInputStream := Res.RawWebResponse.ContentStream;
      LInputStream.Position := 0;
    end
    else if Trim(Res.RawWebResponse.Content) <> EmptyStr then
    begin
      LInputStream := TStringStream.Create(Res.RawWebResponse.Content {$IF NOT DEFINED(FPC)}, TEncoding.UTF8{$ENDIF});
      LDestroyInputStream := True;
    end;

    if (LInputStream = nil) or (LInputStream.Size <= CompressionThreshold) then
      Exit;

    LMemoryStream := TMemoryStream.Create;

    try
      {$IFDEF HORSE_COMPRESSION_BROTLI}
      if LResponseCompressionType = THorseCompressionType.BROTLI then
      begin
        LSuccess := BrotliCompress(LInputStream, LMemoryStream);
      end
      else
      {$ENDIF}
      begin
        {$IF DEFINED(FPC)}
        LZStream := TCompressionStream.Create(Tcompressionlevel.clmax, LMemoryStream, False);
        {$ELSE}
        LZStream := TZCompressionStream.Create(LMemoryStream, TZCompressionLevel.zcMax, LResponseCompressionType.WindowsBits);
        {$ENDIF}
        try
          LZStream.CopyFrom(LInputStream, 0);
          LSuccess := True;
        finally
          LZStream.Free;
        end;
      end;

      if LSuccess then
      begin
        LMemoryStream.Position := 0;
        
        if Res.RawWebResponse.ContentStream <> nil then
        begin
          Res.RawWebResponse.ContentStream := LMemoryStream;
        end
        else
        begin
          Res.RawWebResponse.ContentStream := LMemoryStream;
          Res.RawWebResponse.Content := EmptyStr;
        end;

        Res.RawWebResponse.ContentEncoding := {$IFNDEF FPC}AnsiString{$ENDIF}(LResponseCompressionType.ToString);
        
        {$IF DEFINED(FPC)}
        Res.RawWebResponse.ContentLength := LMemoryStream.Size;
        Res.RawWebResponse.Headers['Vary'] := 'Accept-Encoding';
        {$ELSE}
        Res.RawWebResponse.ContentLength := LMemoryStream.Size;
        Res.RawWebResponse.SetCustomHeader('Vary', 'Accept-Encoding');
        {$ENDIF}
      end;
    except
      LMemoryStream.Free;
      raise;
    end;
  finally
    if LDestroyInputStream then
      LInputStream.Free;
  end;
end;

end.
