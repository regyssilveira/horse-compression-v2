program Sample;

{$APPTYPE CONSOLE}

// Descomente a linha abaixo para habilitar o suporte ao Brotli no exemplo
// {$DEFINE HORSE_COMPRESSION_BROTLI}

uses
  System.SysUtils,
  Horse,
  Horse.Compression in '..\..\src\Horse.Compression.pas',
  Horse.Compression.Types in '..\..\src\Horse.Compression.Types.pas'
  {$IFDEF HORSE_COMPRESSION_BROTLI}
  , Horse.Compression.Brotli in '..\..\src\Horse.Compression.Brotli.pas'
  {$ENDIF};

begin
  THorse.Use(Compression());

  THorse.Get('/text',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    var
      I: Integer;
      LContent: string;
    begin
      LContent := '';
      for I := 1 to 500 do
        LContent := LContent + 'Esta e uma linha de resposta para testar a compressao. ';
      Res.Send(LContent);
    end);

  THorse.Get('/json',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    var
      I: Integer;
      LContent: string;
    begin
      LContent := '{"data": [';
      for I := 1 to 200 do
      begin
        LContent := LContent + Format('{"id": %d, "name": "Item %d", "description": "Descricao do Item %d"}', [I, I, I]);
        if I < 200 then
          LContent := LContent + ',';
      end;
      LContent := LContent + ']}';
      Res.Send(LContent);
    end);

  THorse.Listen(9000);
end.
