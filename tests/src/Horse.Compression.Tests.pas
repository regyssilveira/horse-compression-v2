unit Horse.Compression.Tests;

interface

uses
  DUnitX.TestFramework, Horse, Horse.Commons, Horse.Compression, Horse.Compression.Types,
  {$IFDEF HORSE_COMPRESSION_BROTLI}
  Horse.Compression.Brotli,
  {$ENDIF}
  System.SysUtils, System.Classes, System.Threading, System.Net.HttpClient, System.Net.URLClient;

type
  [TestFixture]
  TTestCompression = class
  private
    const TEST_PORT = 9099;
    class var FClient: THTTPClient;
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;

    [Test]
    procedure TestCompressionThresholdIgnored;

    [Test]
    procedure TestGzipCompressionApplied;

    [Test]
    procedure TestDeflateCompressionApplied;

    {$IFDEF HORSE_COMPRESSION_BROTLI}
    [Test]
    procedure TestBrotliCompressionApplied;
    {$ENDIF}
  end;

implementation

{ TTestCompression }

procedure TTestCompression.SetupFixture;
begin
  FClient := THTTPClient.Create;

  // Registrar rotas de teste com threshold pequeno para fácil validação
  THorse.Use(Compression(100));

  THorse.Get('/small',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    begin
      Res.Send('Pequena'); // 7 bytes - abaixo do threshold (100)
    end);

  THorse.Get('/large',
    procedure(Req: THorseRequest; Res: THorseResponse; Next: TProc)
    var
      I: Integer;
      LText: string;
    begin
      LText := '';
      for I := 1 to 50 do
        LText := LText + 'Esta e uma resposta longa para ser comprimida. ';
      Res.Send(LText);
    end);

  TThread.CreateAnonymousThread(
    procedure
    begin
      THorse.Listen(TEST_PORT);
    end).Start;

  Sleep(1500); // Aguardar o servidor inicializar
end;

procedure TTestCompression.TearDownFixture;
begin
  FClient.Free;
  THorse.StopListen;
  Sleep(500);
end;

procedure TTestCompression.TestCompressionThresholdIgnored;
var
  LRes: IHTTPResponse;
begin
  LRes := FClient.Get(Format('http://localhost:%d/small', [TEST_PORT]));
  Assert.AreEqual(200, LRes.StatusCode);
  Assert.IsTrue(LRes.ContentEncoding.IsEmpty, 'Resposta pequena nao deve ser comprimida');
  Assert.AreEqual('Pequena', LRes.ContentAsString);
end;

procedure TTestCompression.TestGzipCompressionApplied;
var
  LHeaders: TNetHeaders;
  LRes: IHTTPResponse;
begin
  SetLength(LHeaders, 1);
  LHeaders[0] := TNetHeader.Create('Accept-Encoding', 'gzip');
  
  LRes := FClient.Get(Format('http://localhost:%d/large', [TEST_PORT]), nil, LHeaders);
  
  Assert.AreEqual(200, LRes.StatusCode);
  Assert.AreEqual('gzip', LRes.ContentEncoding.ToLower);
  Assert.AreEqual('Accept-Encoding', LRes.HeaderValue['Vary']);
end;

procedure TTestCompression.TestDeflateCompressionApplied;
var
  LHeaders: TNetHeaders;
  LRes: IHTTPResponse;
begin
  SetLength(LHeaders, 1);
  LHeaders[0] := TNetHeader.Create('Accept-Encoding', 'deflate');
  
  LRes := FClient.Get(Format('http://localhost:%d/large', [TEST_PORT]), nil, LHeaders);
  
  Assert.AreEqual(200, LRes.StatusCode);
  Assert.AreEqual('deflate', LRes.ContentEncoding.ToLower);
  Assert.AreEqual('Accept-Encoding', LRes.HeaderValue['Vary']);
end;

{$IFDEF HORSE_COMPRESSION_BROTLI}
procedure TTestCompression.TestBrotliCompressionApplied;
var
  LHeaders: TNetHeaders;
  LRes: IHTTPResponse;
begin
  if not IsBrotliAvailable then
  begin
    Assert.Pass('Brotli library not available, skipping test.');
    Exit;
  end;

  SetLength(LHeaders, 1);
  LHeaders[0] := TNetHeader.Create('Accept-Encoding', 'br');
  
  LRes := FClient.Get(Format('http://localhost:%d/large', [TEST_PORT]), nil, LHeaders);
  
  Assert.AreEqual(200, LRes.StatusCode);
  Assert.AreEqual('br', LRes.ContentEncoding.ToLower);
  Assert.AreEqual('Accept-Encoding', LRes.HeaderValue['Vary']);
end;
{$ENDIF}

initialization
  TDUnitX.RegisterTestFixture(TTestCompression);

end.
