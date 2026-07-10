unit Horse.Compression.Types;

{$IF DEFINED(FPC)}
  {$MODE DELPHI}{$H+}
{$ENDIF}

interface

type
{$SCOPEDENUMS ON}
  THorseCompressionType = (DEFLATE, GZIP, BROTLI);
{$SCOPEDENUMS OFF}

  THorseCompressionTypeHelper = record helper for THorseCompressionType
    function ToString: string;
    function WindowsBits: Integer;
  end;

implementation

function THorseCompressionTypeHelper.ToString: string;
begin
  case Self of
    THorseCompressionType.DEFLATE:
      Result := 'deflate';
    THorseCompressionType.GZIP:
      Result := 'gzip';
    THorseCompressionType.BROTLI:
      Result := 'br';
  end;
end;

function THorseCompressionTypeHelper.WindowsBits: Integer;
begin
  case Self of
    THorseCompressionType.DEFLATE:
      Result := 15;
    THorseCompressionType.GZIP:
      Result := 31;
  else
    Result := 0;
  end;
end;

end.
